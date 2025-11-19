import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { ArrowLeft, Search } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { getCachedData, setCachedData } from '@/utils/dataCache';
import { VoiceInput } from '@/components/VoiceInput';

interface AddressWiseViewProps {
  onBack: () => void;
  onAddressSelect: (addressId: string, voters: any[]) => void;
}

const AddressWiseView = ({ onBack, onAddressSelect }: AddressWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [addresses, setAddresses] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [initialLoad, setInitialLoad] = useState(true);
  const [allVoters, setAllVoters] = useState<any[]>([]);
  const [selectedAcNo, setSelectedAcNo] = useState('all');
  const [acNumbers, setAcNumbers] = useState<string[]>([]);

  // Function to extract AC numbers from voters data
  const extractAcNumbers = (voters: any[]) => {
    try {
      // Extract all part_no values, filter out falsy values, and ensure they're strings
      const acNumbers = voters
        .map(voter => voter.part_no?.toString()?.trim())
        .filter((acNo): acNo is string => !!acNo);

      // Remove duplicates and sort
      const uniqueAcNumbers = [...new Set(acNumbers)].sort((a, b) => a.localeCompare(b, undefined, { numeric: true }));

      console.log('Extracted AC numbers:', uniqueAcNumbers);
      return uniqueAcNumbers;
    } catch (error) {
      console.error('Error extracting AC numbers:', error);
      return [];
    }
  };

  // Function to fetch all voters with AC numbers
  const fetchAllVoters = async () => {
    try {
      const allVoters = [];
      const pageSize = 1000;
      let page = 0;
      let hasMore = true;

      while (hasMore) {
        const { data, error } = await supabase
          .from('voters')
          .select('id, part_no, v_address, v_address_l1')
          .range(page * pageSize, (page + 1) * pageSize - 1);

        if (error) throw error;

        if (data && data.length > 0) {
          allVoters.push(...data);
          page++;
        } else {
          hasMore = false;
        }
      }
      return allVoters;
    } catch (error) {
      console.error('Error fetching voters:', error);
      throw error;
    }
  };

  const getVotersForAddress = async (address: string) => {
    try {
      const voterIds = allVoters
        .filter(voter => ((voter.v_address || voter.v_address_l1 || '').trim()) === address)
        .map(voter => voter.id);

      if (voterIds.length === 0) return [];

      const { data, error } = await supabase
        .from('voters')
        .select('*')
        .in('id', voterIds);

      if (error) throw error;

      return data || [];
    } catch (error) {
      console.error(`Failed to get voters for address: ${address}`, error);
      return [];
    }
  };

  useEffect(() => {
    const fetchAddresses = async () => {
      // Check cache first
      const cacheKey = 'addresses-list';
      const cached = getCachedData(cacheKey);

      if (cached) {
        setAddresses(cached.addresses);
        setAllVoters(cached.allVoters);

        // Extract AC numbers from cached voters
        const uniqueAcNumbers = extractAcNumbers(cached.allVoters);
        setAcNumbers(uniqueAcNumbers);

        setLoading(false);
        setInitialLoad(false);
        return;
      }

      try {
        setLoading(true);
        setInitialLoad(true);

        // Fetch all voters first
        const allVoters = await fetchAllVoters();
        console.log('Fetched voters count:', allVoters.length);

        // Extract and set AC numbers
        const uniqueAcNumbers = extractAcNumbers(allVoters);
        console.log('Setting AC numbers:', uniqueAcNumbers);
        setAcNumbers(uniqueAcNumbers);

        // Group by address with accurate counts
        const addressGroups: { [key: string]: { id: string; address: string; count: number; voters: any[] } } = {};
        allVoters.forEach((voter: any) => {
          const address = (voter.v_address || voter.v_address_l1 || '').trim();
          if (address) {
            const key = address.toLowerCase();
            if (!addressGroups[key]) {
              addressGroups[key] = { id: address, address: address, count: 0, voters: [] };
            }
            addressGroups[key].count++;
          }
        });

        const sortedAddresses = Object.values(addressGroups).sort((a: any, b: any) => a.address.localeCompare(b.address));
        console.log('Setting addresses:', sortedAddresses.length);
        setAddresses(sortedAddresses);

        // Cache the results
        setAllVoters(allVoters);
        setCachedData(cacheKey, { addresses: sortedAddresses, allVoters });
      } catch (err) {
        console.error('Failed to fetch addresses:', err);
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchAddresses();
  }, []);

  const filteredAddresses = useMemo(() => {
    if (!addresses || !allVoters) return [];

    const filtered = addresses.filter(addr => {
      const addressMatch = addr.address.toLowerCase().includes(searchTerm.toLowerCase());

      // If no AC filter is selected or it's 'all', just match the address
      if (selectedAcNo === 'all') return addressMatch;

      // Otherwise, find if any voter at this address matches the selected AC number
      const votersAtAddress = allVoters.filter(voter => {
        const voterAddress = (voter.v_address || voter.v_address_l1 || '').trim();
        return voterAddress === addr.address;
      });

      const hasMatchingAc = votersAtAddress.some(voter => {
        const voterAcNo = voter.part_no?.toString().trim();
        return voterAcNo === selectedAcNo;
      });

      return addressMatch && hasMatchingAc;
    });

    // Sort addresses by count in descending order
    return [...filtered].sort((a, b) => b.count - a.count);
  }, [addresses, searchTerm, selectedAcNo, allVoters]);

  const handleAddressClick = async (address: any) => {
    try {
      setLoading(true);

      // Use the pre-fetched voters for this address if available
      if (address.voters && address.voters.length > 0) {
        console.log(`Found ${address.voters.length} voters for address:`, address.address);
        onAddressSelect(address.id, address.voters);
        return;
      }

      // Fallback: If we don't have the voters pre-fetched, fetch them now
      console.log('Fetching voters for address:', address.address);
      const voters = await getVotersForAddress(address.address);

      if (voters.length > 0) {
        console.log(`Found ${voters.length} voters for address:`, address.address);
        onAddressSelect(address.id, voters);
      } else {
        console.warn('No voters found for address:', address.address);
        onAddressSelect(address.id, []);
      }

    } catch (err) {
      console.error(`Failed to fetch voters for address: ${address.address}`, err);
      onAddressSelect(address.id, []);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-background flex flex-col">
      {/* Header - Sticky */}
      <div className="bg-primary text-primary-foreground p-4 sticky top-0 z-50 shadow-lg">
        <div className="flex items-center gap-3 mb-4">
          <Button
            variant="ghost"
            size="sm"
            onClick={onBack}
            className="text-primary-foreground hover:bg-white/10"
          >
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.addresswise')}</h1>
        </div>

        <div className="space-y-3">
          <div className="space-y-3">
            <div className="flex-1 relative">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
              <VoiceInput
                placeholder="Search address..."
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                className="pl-10 h-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60 w-full"
              />
            </div>
            <div className="w-full">
              <Select value={selectedAcNo} onValueChange={setSelectedAcNo}>
                <SelectTrigger className="w-full bg-white/10 border-white/20 text-primary-foreground">
                  <SelectValue placeholder="All AC Numbers" />
                </SelectTrigger>
                <SelectContent className="max-h-60 overflow-y-auto">
                  <SelectItem value="all">All AC Numbers</SelectItem>
                  {acNumbers && acNumbers.length > 0 ? (
                    acNumbers.map(acNo => (
                      <SelectItem key={acNo} value={acNo}>
                        AC {acNo}
                      </SelectItem>
                    ))
                  ) : (
                    <div className="px-3 py-2 text-sm text-muted-foreground">
                      No AC numbers found
                    </div>
                  )}
                </SelectContent>
              </Select>
            </div>
          </div>
        </div>
      </div>

      {/* Results - Scrollable */}
      <div className="p-4 flex-1 overflow-y-auto">
        <div className="text-sm text-muted-foreground mb-4">
          Total: {loading && initialLoad ? '...' : filteredAddresses.length}
        </div>

        <div className="space-y-3">
          {loading && initialLoad ? (
            // Skeleton loading - show immediately for instant feedback
            Array.from({ length: 8 }).map((_, index) => (
              <Card key={`skeleton-${index}`} className="card-elevated p-4 border-border">
                <div className="flex items-center justify-between">
                  <div className="flex-1">
                    <Skeleton className="h-6 w-6 mb-2" />
                    <Skeleton className="h-4 w-full max-w-md" />
                  </div>
                  <Skeleton className="h-6 w-12" />
                </div>
              </Card>
            ))
          ) : (
            filteredAddresses.map((address, index) => (
              <Card
                key={address.id}
                className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow"
                onClick={() => handleAddressClick(address)}
              >
                <div className="flex items-center justify-between">
                  <div className="flex-1">
                    <div className="flex items-center gap-2 mb-1">
                      <span className="font-bold text-lg">{index + 1}</span>
                    </div>
                    <p className="text-sm">{address.address}</p>
                  </div>
                  <div className="text-right">
                    <span className="text-lg font-bold">{address.count}</span>
                  </div>
                </div>
              </Card>
            ))
          )}
        </div>

        {!loading && !initialLoad && filteredAddresses.length === 0 && (
          <div className="text-center py-12">
            <p className="text-muted-foreground">No addresses found</p>
          </div>
        )}
      </div>
    </div>
  );
};

export default AddressWiseView;