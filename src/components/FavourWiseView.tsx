import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { ArrowLeft, Search } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { getCachedData, setCachedData } from '@/utils/dataCache';
import { VoiceInput } from '@/components/VoiceInput';

interface FavourWiseViewProps {
  onBack: () => void;
  onFavourSelect: (favour: string, voters: any[]) => void;
}

const FavourWiseView = ({ onBack, onFavourSelect }: FavourWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [favours, setFavours] = useState<{ favour: string; count: number }[]>([]);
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
    const fetchFavours = async () => {
      const cacheKey = 'favours-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setFavours(cached.favours);
        setAllVoters(cached.allVoters || []);
        const uniqueAcNumbers = extractAcNumbers(cached.allVoters || []);
        setAcNumbers(uniqueAcNumbers);
        setLoading(false);
        setInitialLoad(false);
        return;
      }

      try {
        setLoading(true);
        setInitialLoad(true);

        // Use optimized RPC function
        const { data, error } = await supabase.rpc('get_favour_counts');

        if (error) {
          console.error('RPC error, using fallback:', error);
          // Fallback: limited direct query
          const { data: fallbackData, error: fallbackError } = await supabase
            .from('voters')
            .select('favor_status, part_no')
            .limit(5000);

          if (fallbackError) throw fallbackError;

          // Process fallback data
          const favourGroups: { [key: string]: { favour: string; count: number } } = {};
          (fallbackData || []).forEach((voter: any) => {
            const favour = (voter.favor_status || '').trim();
            const favourKey = favour || 'Unknown';
            const key = favourKey.toLowerCase();
            if (key !== 'voted') {
              if (!favourGroups[key]) {
                favourGroups[key] = { favour: favourKey, count: 0 };
              }
              favourGroups[key].count++;
            }
          });

          const sortedFavours = Object.values(favourGroups).sort((a, b) => b.count - a.count);
          setFavours(sortedFavours);
          setAllVoters(fallbackData || []);
          const uniqueAcNumbers = extractAcNumbers(fallbackData || []);
          setAcNumbers(uniqueAcNumbers);
          setCachedData(cacheKey, { favours: sortedFavours, allVoters: fallbackData || [] });
          setLoading(false);
          setInitialLoad(false);
          return;
        }

        // Process RPC data
        const uniqueAcNumbers = Array.from(
          new Set((data || []).map((row: any) => row.part_no).filter(Boolean))
        ).sort((a: string, b: string) => a.localeCompare(b, undefined, { numeric: true }));

        setAcNumbers(uniqueAcNumbers as string[]);

        // Group by favour
        const favourGroups: { [key: string]: { favour: string; count: number; partNos: Set<string> } } = {};
        (data || []).forEach((row: any) => {
          const favourKey = row.favour_status || 'Unknown';
          const key = favourKey.toLowerCase();
          if (key !== 'voted') {
            if (!favourGroups[key]) {
              favourGroups[key] = { favour: favourKey, count: 0, partNos: new Set() };
            }
            favourGroups[key].count += Number(row.voter_count || 1);
            if (row.part_no) {
              favourGroups[key].partNos.add(row.part_no);
            }
          }
        });

        const sortedFavours = Object.values(favourGroups)
          .map(f => ({ ...f, partNos: Array.from(f.partNos) }))
          .sort((a, b) => b.count - a.count);
        setFavours(sortedFavours);

        // Store minimal data
        const minimalVoters = (data || []).map((row: any) => ({
          favor_status: row.favour_status,
          part_no: row.part_no
        }));
        setAllVoters(minimalVoters);

        setCachedData(cacheKey, { favours: sortedFavours, allVoters: minimalVoters });
      } catch (err) {
        console.error('Failed to fetch favours:', err);
        toast({ title: 'Error', description: 'Could not load favour data.', variant: 'destructive' });
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchFavours();
  }, []);

  const filteredFavours = useMemo(() => {
    if (!favours) return [];

    return favours.filter(f => {
      const searchTermMatch = f.favour.toLowerCase().includes(searchTerm.toLowerCase());
      if (!searchTermMatch) return false;

      if (selectedAcNo === 'all') return true;

      return allVoters.some(voter => {
        const vFavour = (voter.favor_status || '').trim();
        const favourKey = vFavour || 'Others';
        return favourKey.toLowerCase() === f.favour.toLowerCase() && voter.part_no?.toString().trim() === selectedAcNo;
      });
    });
  }, [favours, searchTerm, selectedAcNo, allVoters]);

  const handleFavourClick = async (favourData: { favour: string; count: number }) => {
    try {
      setLoading(true);

      // For large categories (>10000), show a message
      if (favourData.count > 10000) {
        console.log(`Large favour category (${favourData.count} voters) - too many to display at once`);
        toast({
          title: 'Large Category',
          description: `This category has ${favourData.count.toLocaleString()} voters. Please use the Search page with Party/Favour filter instead.`,
          variant: 'default'
        });
        setLoading(false);
        return;
      }

      // Fetch ALL voters for this favour using pagination
      const allVoters = [];
      const pageSize = 1000;
      let page = 0;
      let hasMore = true;

      while (hasMore) {
        let query;

        if (favourData.favour === 'Others' || favourData.favour === 'Unknown') {
          // For 'Others'/'Unknown', query for NULL or empty favor_status
          query = supabase
            .from('voters')
            .select('*')
            .or('favor_status.is.null,favor_status.eq.""')
            .range(page * pageSize, (page + 1) * pageSize - 1);
        } else {
          // For specific favour, exact match
          query = supabase
            .from('voters')
            .select('*')
            .eq('favor_status', favourData.favour)
            .range(page * pageSize, (page + 1) * pageSize - 1);
        }

        const { data, error } = await query;

        if (error) {
          console.error('Error fetching voters for favour:', error);
          throw error;
        }

        if (data && data.length > 0) {
          allVoters.push(...data);
          page++;

          if (data.length < pageSize) {
            hasMore = false;
          }
        } else {
          hasMore = false;
        }
      }

      console.log(`Found ${allVoters.length} voters for favour: ${favourData.favour}`);
      onFavourSelect(favourData.favour, allVoters);
    } catch (err) {
      console.error('Failed to fetch voters for favour:', err);
      onFavourSelect(favourData.favour, []);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-background flex flex-col">
      <div className="bg-primary text-primary-foreground p-4 sticky top-0 z-50 shadow-lg">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.favourwise')}</h1>
        </div>
        <div className="space-y-2">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
            <VoiceInput
              placeholder={t('placeholder.searchFavour')}
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="pl-10 h-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60"
            />
          </div>
          <Select value={selectedAcNo} onValueChange={setSelectedAcNo}>
            <SelectTrigger className="w-full bg-white/10 border-white/20 text-primary-foreground">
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
      <div className="p-4 space-y-3 flex-1 overflow-y-auto">
        {loading && initialLoad ? (
          Array.from({ length: 8 }).map((_, index) => (
            <Card key={`skeleton-${index}`} className="card-elevated p-4 border-border">
              <div className="flex items-center justify-between">
                <Skeleton className="h-5 w-48" />
                <Skeleton className="h-6 w-12" />
              </div>
            </Card>
          ))
        ) : (
          filteredFavours.map((f, index) => {
            // Translate known party names
            const partyName = f.favour.toUpperCase() === 'BJP' ? t('party.bjp') :
              f.favour.toLowerCase() === 'others' ? t('party.others') :
                f.favour;

            return (
              <Card key={f.favour} className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow" onClick={() => handleFavourClick(f)}>
                <div className="flex items-center justify-between">
                  <p className="font-semibold">{index + 1}. {partyName}</p>
                  <div className="text-right font-bold text-lg">{f.count}</div>
                </div>
              </Card>
            );
          })
        )}

        {!loading && !initialLoad && filteredFavours.length === 0 && (
          <div className="text-center py-12">
            <p className="text-muted-foreground">No favours found</p>
          </div>
        )}
      </div>
    </div>
  );
};

export default FavourWiseView;
