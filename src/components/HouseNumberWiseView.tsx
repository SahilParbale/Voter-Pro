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
  const [selectedAcNo, setSelectedAcNo] = useState('all');
  const [acNumbers, setAcNumbers] = useState<string[]>([]);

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

  useEffect(() => {
    const fetchHouseNumbers = async () => {
      const cacheKey = 'houseNumbers-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setHouseNumbers(cached.houseNumbers);
        setAllVoters(cached.allVoters);
        const uniqueAcNumbers = extractAcNumbers(cached.allVoters);
        setAcNumbers(uniqueAcNumbers);
        setLoading(false);
        setInitialLoad(false);
        return;
      }

      try {
        setLoading(true);
        setInitialLoad(true);

        const fetchedVoters = [];
        const pageSize = 1000;
        let page = 0;
        let hasMore = true;

        while (hasMore) {
          const { data, error } = await supabase
            .from('voters')
            .select('*')
            .range(page * pageSize, (page + 1) * pageSize - 1);

          if (error) throw error;

          if (data && data.length > 0) {
            fetchedVoters.push(...data);
            page++;
          } else {
            hasMore = false;
          }
        }

        setAllVoters(fetchedVoters);

        const uniqueAcNumbers = extractAcNumbers(fetchedVoters);
        setAcNumbers(uniqueAcNumbers);

        const houseNumberGroups: { [key: string]: { id: string; houseNumber: string; address: string; count: number } } = {};
        fetchedVoters.forEach((voter: any) => {
          const houseNumber = voter.house_number || '';
          const address = voter.v_address || voter.v_address_l1 || '';

          if (houseNumber && houseNumber.trim()) {
            const key = houseNumber.toLowerCase().trim();

            if (!houseNumberGroups[key]) {
              houseNumberGroups[key] = { id: houseNumber, houseNumber: houseNumber, address: address, count: 0 };
            }
            houseNumberGroups[key].count++;
          } else {
            const othersKey = 'others';
            if (!houseNumberGroups[othersKey]) {
              houseNumberGroups[othersKey] = { id: 'Others', houseNumber: 'Others', address: 'Voters without house numbers', count: 0 };
            }
            houseNumberGroups[othersKey].count++;
          }
        });

        const sortedHouseNumbers = Object.values(houseNumberGroups).sort((a: any, b: any) => {
          if (a.houseNumber === 'Others') return 1;
          if (b.houseNumber === 'Others') return -1;
          return b.count - a.count;
        });

        setHouseNumbers(sortedHouseNumbers);

        setCachedData(cacheKey, { houseNumbers: sortedHouseNumbers, allVoters: fetchedVoters });
      } catch (err) {
        console.error('Failed to fetch house numbers:', err);
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchHouseNumbers();
  }, []);

  const filteredHouseNumbers = useMemo(() => {
    if (!houseNumbers) return [];

    return houseNumbers.filter(house => {
      const searchTermMatch = house.houseNumber.toLowerCase().includes(searchTerm.toLowerCase());

      if (!searchTermMatch) return false;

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
    });
  }, [houseNumbers, searchTerm, selectedAcNo, allVoters]);

  const handleHouseNumberClick = async (house: any) => {
    try {
      setLoading(true);
      let allHouseVoters: any[] = [];

      if (house.houseNumber === 'Others') {
        allHouseVoters = allVoters.filter(voter => !voter.house_number || !voter.house_number.trim());
      } else {
        allHouseVoters = allVoters.filter(voter => voter.house_number === house.houseNumber);
      }

      onHouseNumberSelect(house.houseNumber, allHouseVoters);

    } catch (err) {
      console.error('Failed to get voters for house number:', err);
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
              placeholder="Search house number..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="pl-10 h-10 bg-white/10 border-white/20 text-white placeholder:text-white/60 focus:bg-white/20"
            />
          </div>
          <Select value={selectedAcNo} onValueChange={setSelectedAcNo}>
            <SelectTrigger className="w-full bg-white/10 border-white/20 text-white">
              <SelectValue placeholder="All AC Numbers" />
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

      <div className="p-4 flex-1 overflow-y-auto">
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
            {filteredHouseNumbers.map((house, index) => (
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