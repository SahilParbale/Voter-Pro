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

  // Optimized: Fetch address counts using RPC (no need to fetch all voters)
  const fetchAddressCounts = async () => {
    try {
      const { data, error } = await supabase.rpc('get_address_counts');

      if (error) {
        console.error('RPC error, falling back to direct query:', error);
        // Fallback: use limited direct query
        const { data: fallbackData, error: fallbackError } = await supabase
          .from('voters')
          .select('part_no, v_address, v_address_l1')
          .not('v_address', 'is', null)
          .limit(5000);

        if (fallbackError) throw fallbackError;
        return fallbackData || [];
      }

      return data || [];
    } catch (error) {
      console.error('Error fetching address counts:', error);
      throw error;
    }
  };

  const getVotersForAddress = async (address: string) => {
    try {
      const voterIds = allVoters
        .filter(voter => ((voter.v_address || voter.v_address_l1 || '').trim()) === address)
        .map(voter => voter.id);

      if (voterIds.length === 0) return [];

      // Chunk the IDs to avoid URL length limits (400 Bad Request)
      const chunkSize = 150;
      const chunks = [];
      for (let i = 0; i < voterIds.length; i += chunkSize) {
        chunks.push(voterIds.slice(i, i + chunkSize));
      }

      console.log(`Fetching ${voterIds.length} voters in ${chunks.length} chunks...`);

      const results = await Promise.all(chunks.map(async (chunk) => {
        const { data, error } = await supabase
          .from('voters')
          .select('*')
          .in('id', chunk);

        if (error) throw error;
        return data || [];
      }));

      // Flatten the results
      return results.flat();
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
        setAcNumbers(cached.acNumbers || []);
        setLoading(false);
        setInitialLoad(false);
        return;
      }

      try {
        setLoading(true);
        setInitialLoad(true);

        // Use optimized RPC function to get address counts
        const addressData = await fetchAddressCounts();
        console.log('Fetched address data count:', addressData.length);

        // Extract unique AC numbers
        const uniqueAcNumbers = Array.from(
          new Set(addressData.map((row: any) => row.part_no).filter(Boolean))
        ).sort((a: string, b: string) => a.localeCompare(b, undefined, { numeric: true }));

        console.log('Setting AC numbers:', uniqueAcNumbers);
        setAcNumbers(uniqueAcNumbers as string[]);

        // Group by address
        const addressGroups: { [key: string]: any } = {};
        addressData.forEach((row: any) => {
          const address = row.address || (row.v_address || row.v_address_l1 || '').trim();
          if (address) {
            const key = address.toLowerCase();
            if (!addressGroups[key]) {
              addressGroups[key] = {
                id: address,
                address: address,
                addressEn: row.address_en || row.v_address_l1 || '',
                addressMr: row.address_mr || row.v_address || '',
                count: 0,
                partNos: new Set()
              };
            }
            // Sum up voter counts
            addressGroups[key].count += Number(row.voter_count || 1);
            if (row.part_no) {
              addressGroups[key].partNos.add(row.part_no);
            }
          }
        });

        const sortedAddresses = Object.values(addressGroups)
          .map((addr: any) => ({
            ...addr,
            partNos: Array.from(addr.partNos)
          }))
          .sort((a: any, b: any) => b.count - a.count); // Sort by count descending

        console.log('Setting addresses:', sortedAddresses.length);
        setAddresses(sortedAddresses);

        // Cache the results (without storing all voters)
        setCachedData(cacheKey, {
          addresses: sortedAddresses,
          acNumbers: uniqueAcNumbers
        });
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
    if (!addresses) return [];

    const filtered = addresses.filter(addr => {
      const term = searchTerm.toLowerCase();
      const addressMatch = addr.address.toLowerCase().includes(term) ||
        (addr.addressEn && addr.addressEn.toLowerCase().includes(term)) ||
        (addr.addressMr && addr.addressMr.toLowerCase().includes(term));

      if (!addressMatch) return false;

      // If no AC filter is selected or it's 'all', just match the address
      if (selectedAcNo === 'all') return true;

      // Check if this address has voters from the selected AC number
      return addr.partNos && addr.partNos.includes(selectedAcNo);
    });

    // Already sorted by count descending
    return filtered;
  }, [addresses, searchTerm, selectedAcNo]);

  const handleAddressClick = async (address: any) => {
    try {
      setLoading(true);

      // Fetch ALL voters for this specific address using pagination
      console.log('Fetching voters for address:', address.address);

      const allVoters = [];
      const pageSize = 1000;
      let page = 0;
      let hasMore = true;

      while (hasMore) {
        const { data, error } = await supabase
          .from('voters')
          .select('*')
          .or(`v_address.eq.${address.address},v_address_l1.eq.${address.address}`)
          .range(page * pageSize, (page + 1) * pageSize - 1);

        if (error) {
          console.error('Error fetching voters:', error);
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

      if (allVoters.length > 0) {
        console.log(`Found ${allVoters.length} voters for address:`, address.address);
        onAddressSelect(address.id, allVoters);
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
          <h1 className="text-lg font-semibold">{t('reports.address')}</h1>
        </div>

        <div className="space-y-3">
          <div className="space-y-3">
            <div className="flex-1 relative">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
              <Input
                placeholder={t('placeholder.searchAddress')}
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