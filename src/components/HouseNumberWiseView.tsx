import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { ArrowLeft, Search, Building } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { getCachedData, setCachedData } from '@/utils/dataCache';
import { VoiceInput } from '@/components/VoiceInput';

interface HouseNumberWiseViewProps {
  onBack: () => void;
  onHouseNumberSelect: (houseNumber: string, voters: any[]) => void;
}

const HouseNumberWiseView = ({ onBack, onHouseNumberSelect }: HouseNumberWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [houseNumbers, setHouseNumbers] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [initialLoad, setInitialLoad] = useState(true);
  const [allVoters, setAllVoters] = useState<any[]>([]);
  const [selectedAcNo, setSelectedAcNo] = useState(() => {
    return localStorage.getItem('house_number_view_ac_no') || '1';
  });
  const [acNumbers, setAcNumbers] = useState<string[]>([]);

  useEffect(() => {
    localStorage.setItem('house_number_view_ac_no', selectedAcNo);
  }, [selectedAcNo]);

  const extractAcNumbers = (voters: any[]) => {
    try {
      const acNumbers = voters
        .map(voter => voter.part_no?.toString()?.trim())
        .filter((acNo): acNo is string => !!acNo);
      const uniqueAcNumbers = [...new Set(acNumbers)].sort((a, b) => a.localeCompare(b, undefined, { numeric: true }));
      return uniqueAcNumbers;
    } catch (error) {
      console.error('Error extracting AC numbers:', error);
      return [];
    }
  };

  const [visibleCount, setVisibleCount] = useState(50);

  // Helper to fetch all data with pagination to bypass limits
  const fetchAllWithPagination = async (queryBuilder: any, pageSize = 10000) => {
    let allData: any[] = [];
    let page = 0;
    let hasMore = true;

    while (hasMore) {
      const { data, error } = await queryBuilder
        .range(page * pageSize, (page + 1) * pageSize - 1);

      if (error) throw error;

      if (data && data.length > 0) {
        allData = [...allData, ...data];
        if (data.length < pageSize) {
          hasMore = false;
        } else {
          page++;
        }
      } else {
        hasMore = false;
      }
    }
    return allData;
  };

  useEffect(() => {
    const fetchHouseNumbers = async () => {
      // Create cache key based on selected AC number
      const cacheKey = selectedAcNo === 'all'
        ? 'houseNumbers-list-rpc'
        : `houseNumbers-list-rpc-ac-${selectedAcNo}`;

      const cached = getCachedData(cacheKey);
      if (cached) {
        setHouseNumbers(cached);
        setLoading(false);
        setInitialLoad(false);
        return;
      }

      try {
        setLoading(true);
        if (houseNumbers.length > 0) {
          setInitialLoad(false); // Don't show skeleton if we already have data
        } else {
          setInitialLoad(true);
        }

        // Use the new RPC function with AC number parameter
        let query;
        if (selectedAcNo === 'all') {
          query = (supabase as any).rpc('get_house_number_counts');
        } else {
          query = (supabase as any).rpc('get_house_number_counts_by_ac', { p_part_no: selectedAcNo });
        }

        const data = await fetchAllWithPagination(query, 50000);

        // Transform data to match expected structure
        const formattedData = data.map((item: any) => ({
          id: item.house_number,
          houseNumber: item.house_number,
          address: item.house_number === 'Others' ? 'Voters without house numbers' : '',
          count: item.count
        }));

        setHouseNumbers(formattedData);
        setCachedData(cacheKey, formattedData);
      } catch (err) {
        console.error('Failed to fetch house numbers:', err);
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchHouseNumbers();
  }, [selectedAcNo]); // Re-fetch when AC number changes

  // Fetch unique AC numbers (part_no)
  useEffect(() => {
    const fetchAcNumbers = async () => {
      const cacheKey = 'unique-part-numbers';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setAcNumbers(cached);
        return;
      }

      try {
        // Use the RPC function to get distinct part numbers
        const { data, error } = await (supabase as any).rpc('get_distinct_part_numbers');

        if (error) throw error;

        if (data) {
          // Extract part_no values from the result
          const sortedAcNumbers = data.map((item: any) => item.part_no).filter(Boolean);
          setAcNumbers(sortedAcNumbers as string[]);
          setCachedData(cacheKey, sortedAcNumbers);
        }
      } catch (err) {
        console.error('Failed to fetch AC numbers:', err);
      }
    };

    fetchAcNumbers();
  }, []);

  const getVotersForHouse = async (houseNumber: string) => {
    try {
      const allVoters = [];
      const pageSize = 1000;
      let page = 0;
      let hasMore = true;

      while (hasMore) {
        let query;
        if (houseNumber === 'Others') {
          query = supabase
            .from('voters')
            .select('*')
            .or('house_number.is.null,house_number.eq.""');

          // Apply AC filter if selected
          if (selectedAcNo !== 'all') {
            query = query.eq('part_no', selectedAcNo);
          }

          query = query.range(page * pageSize, (page + 1) * pageSize - 1);
        } else {
          query = supabase
            .from('voters')
            .select('*')
            .eq('house_number', houseNumber);

          // Apply AC filter if selected
          if (selectedAcNo !== 'all') {
            query = query.eq('part_no', selectedAcNo);
          }

          query = query.range(page * pageSize, (page + 1) * pageSize - 1);
        }

        const { data, error } = await query;

        if (error) {
          console.error('Error fetching voters for house:', error);
          throw error;
        }

        if (data && data.length > 0) {
          allVoters.push(...data);
          page++;

          // If we got less than pageSize, we've reached the end
          if (data.length < pageSize) {
            hasMore = false;
          }
        } else {
          hasMore = false;
        }
      }

      return allVoters;
    } catch (error) {
      console.error(`Failed to get voters for house: ${houseNumber}`, error);
      return [];
    }
  };

  const filteredHouseNumbers = useMemo(() => {
    if (!houseNumbers) return [];

    return houseNumbers.filter(house => {
      const searchTermMatch = house.houseNumber.toLowerCase().includes(searchTerm.toLowerCase());

      if (!searchTermMatch) return false;

      // AC filtering is disabled for performance as we don't have per-voter data loaded
      /*
      if (selectedAcNo === 'all') return true;

      if (house.houseNumber === 'Others') {
        return allVoters.some(voter =>
          (!voter.house_number || !voter.house_number.trim()) &&
          voter.part_no?.toString().trim() === selectedAcNo
        );
      }

      return allVoters.some(voter =>
        voter.house_number === house.houseNumber &&
        voter.part_no?.toString().trim() === selectedAcNo
      );
      */
      return true;
    });
  }, [houseNumbers, searchTerm, selectedAcNo]);

  const visibleHouseNumbers = useMemo(() => {
    return filteredHouseNumbers.slice(0, visibleCount);
  }, [filteredHouseNumbers, visibleCount]);

  const handleScroll = (e: any) => {
    const bottom = e.target.scrollHeight - e.target.scrollTop === e.target.clientHeight;
    if (bottom) {
      setVisibleCount(prev => Math.min(prev + 50, filteredHouseNumbers.length));
    }
  };

  const handleHouseNumberClick = async (house: any) => {
    try {
      setLoading(true);

      console.log('Fetching voters for house:', house.houseNumber);
      const voters = await getVotersForHouse(house.houseNumber);

      console.log(`Found ${voters.length} voters for house number ${house.houseNumber}`);

      if (voters.length > 0) {
        onHouseNumberSelect(house.houseNumber, voters);
      } else {
        console.warn('No voters found for house:', house.houseNumber);
        onHouseNumberSelect(house.houseNumber, []);
      }

    } catch (err) {
      console.error('Failed to get voters for house number:', err);
      onHouseNumberSelect(house.houseNumber, []);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-background flex flex-col">
      <div className="bg-primary text-white p-4 border-b border-primary-dark sticky top-0 z-50 shadow-lg">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="icon" onClick={onBack} className="text-white hover:bg-white/20">
            <ArrowLeft className="w-5 h-5" />
          </Button>
          <div className="flex items-center gap-2">
            <Building className="w-6 h-6" />
            <div>
              <h1 className="text-xl font-bold">{t('reports.housenumber')}</h1>
              <p className="text-white/80 text-sm">View voters by house number</p>
            </div>
          </div>
        </div>

        <div className="space-y-2">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-white/60 z-10" />
            <VoiceInput
              placeholder={t('placeholder.searchHouseNumber')}
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="pl-10 h-10 bg-white/10 border-white/20 text-white placeholder:text-white/60 focus:bg-white/20"
            />
          </div>
          <Select value={selectedAcNo} onValueChange={setSelectedAcNo}>
            <SelectTrigger className="w-full bg-white/10 border-white/20 text-white">
              <SelectValue placeholder={t('placeholder.allACNumbers')} />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value="all">All AC Numbers</SelectItem>
              {acNumbers.map(acNo => (
                <SelectItem key={acNo} value={acNo}>AC {acNo}</SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
      </div>

      <div
        className="p-4 flex-1 overflow-y-auto"
        onScroll={handleScroll}
      >
        <div className="text-sm text-muted-foreground mb-4">
          Total: {loading && initialLoad ? '...' : filteredHouseNumbers.length} house numbers
        </div>

        {loading && initialLoad ? (
          <div className="space-y-3">
            {Array.from({ length: 8 }).map((_, index) => (
              <Card key={`skeleton-${index}`} className="card-elevated p-4 border-border">
                <div className="flex items-center justify-between">
                  <div className="flex-1">
                    <div className="flex items-center gap-2 mb-2">
                      <Skeleton className="h-6 w-6" />
                      <Skeleton className="h-4 w-32" />
                    </div>
                    <Skeleton className="h-4 w-full max-w-md" />
                  </div>
                  <div className="text-right">
                    <Skeleton className="h-6 w-12" />
                    <Skeleton className="h-3 w-16 mt-1" />
                  </div>
                </div>
              </Card>
            ))}
          </div>
        ) : (
          <div className="space-y-3">
            {visibleHouseNumbers.map((house, index) => (
              <Card
                key={house.id}
                className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow"
                onClick={() => handleHouseNumberClick(house)}
              >
                <div className="flex items-center justify-between">
                  <div className="flex-1">
                    <div className="flex items-center gap-2 mb-1">
                      <span className="font-bold text-lg">{index + 1}</span>
                      <span className="text-sm text-muted-foreground">
                        House No: {house.houseNumber}
                      </span>
                    </div>
                  </div>
                  <div className="text-right">
                    <span className="text-lg font-bold text-primary">{house.count}</span>
                    <p className="text-xs text-muted-foreground">voters</p>
                  </div>
                </div>
              </Card>
            ))}

            {!loading && !initialLoad && visibleCount < filteredHouseNumbers.length && (
              <div className="text-center py-4">
                <p className="text-sm text-muted-foreground">{t('search.loadingMore')}</p>
              </div>
            )}
          </div>
        )}

        {filteredHouseNumbers.length === 0 && !loading && !initialLoad && (
          <div className="text-center py-8">
            <Building className="w-12 h-12 text-muted-foreground mx-auto mb-4" />
            <p className="text-muted-foreground">No house numbers found</p>
            <p className="text-xs text-muted-foreground mt-2">
              Check console for debugging information
            </p>
          </div>
        )}
      </div>
    </div>
  );
};

export default HouseNumberWiseView;