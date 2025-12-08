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

interface NagarWiseViewProps {
  onBack: () => void;
  onNagarSelect: (nagar: string, voters: any[]) => void;
}

const NagarWiseView = ({ onBack, onNagarSelect }: NagarWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [nagars, setNagars] = useState<{ nagar: string; count: number }[]>([]);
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
    const fetchNagars = async () => {
      const cacheKey = 'nagars-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setNagars(cached.nagars);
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
        const { data, error } = await supabase.rpc('get_nagar_counts');

        if (error) {
          console.error('RPC error, using fallback:', error);
          const { data: fallbackData, error: fallbackError } = await supabase
            .from('voters')
            .select('nagar, part_no')
            .not('nagar', 'is', null)
            .neq('nagar', '')
            .limit(5000);

          if (fallbackError) throw fallbackError;

          const nagarGroups: { [key: string]: { nagar: string; count: number } } = {};
          (fallbackData || []).forEach((voter: any) => {
            const nagar = (voter.nagar || '').trim();
            const nagarKey = nagar || 'Others';
            const key = nagarKey.toLowerCase();
            if (!nagarGroups[key]) {
              nagarGroups[key] = { nagar: nagarKey, count: 0 };
            }
            nagarGroups[key].count++;
          });

          const sortedNagars = Object.values(nagarGroups).sort((a, b) => b.count - a.count);
          setNagars(sortedNagars);
          setAllVoters(fallbackData || []);
          setCachedData(cacheKey, { nagars: sortedNagars, allVoters: fallbackData || [] });
          setLoading(false);
          setInitialLoad(false);
          return;
        }

        const uniqueAcNumbers = Array.from(
          new Set((data || []).map((row: any) => row.part_no).filter(Boolean))
        ).sort((a: string, b: string) => a.localeCompare(b, undefined, { numeric: true }));
        setAcNumbers(uniqueAcNumbers as string[]);

        const nagarGroups: { [key: string]: any } = {};
        (data || []).forEach((row: any) => {
          const nagarKey = row.nagar || 'Others';
          const key = nagarKey.toLowerCase();
          if (!nagarGroups[key]) {
            nagarGroups[key] = { nagar: nagarKey, count: 0, partNos: new Set() };
          }
          nagarGroups[key].count += Number(row.voter_count || 1);
          if (row.part_no) nagarGroups[key].partNos.add(row.part_no);
        });

        const sortedNagars = Object.values(nagarGroups)
          .map(n => ({ ...n, partNos: Array.from(n.partNos) }))
          .sort((a: any, b: any) => b.count - a.count);
        setNagars(sortedNagars);

        const minimalVoters = (data || []).map((row: any) => ({ nagar: row.nagar, part_no: row.part_no }));
        setAllVoters(minimalVoters);
        setCachedData(cacheKey, { nagars: sortedNagars, allVoters: minimalVoters });
      } catch (err) {
        console.error('Failed to fetch nagars:', err);
        toast({ title: 'Error', description: 'Could not load nagar data.', variant: 'destructive' });
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchNagars();
  }, []);

  const filteredNagars = useMemo(() => {
    if (!nagars) return [];

    return nagars.filter(n => {
      const searchTermMatch = n.nagar.toLowerCase().includes(searchTerm.toLowerCase());
      if (!searchTermMatch) return false;

      if (selectedAcNo === 'all') return true;

      return allVoters.some(voter => {
        const vNagar = (voter.nagar || '').trim();
        const nagarKey = vNagar || 'Others';
        return nagarKey.toLowerCase() === n.nagar.toLowerCase() && voter.part_no?.toString().trim() === selectedAcNo;
      });
    });
  }, [nagars, searchTerm, selectedAcNo, allVoters]);

  const handleNagarClick = (nagarData: { nagar: string }) => {
    const votersForNagar = allVoters.filter(voter => {
      const vNagar = (voter.nagar || '').trim();
      if (nagarData.nagar === 'Others') {
        return !vNagar;
      }
      return vNagar.toLowerCase() === nagarData.nagar.toLowerCase();
    });
    onNagarSelect(nagarData.nagar, votersForNagar);
  };

  return (
    <div className="min-h-screen bg-background flex flex-col">
      <div className="bg-primary text-primary-foreground p-4 sticky top-0 z-50 shadow-lg">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.nagar')}</h1>
        </div>
        <div className="space-y-2">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
            <VoiceInput
              placeholder={t('placeholder.searchNagar')}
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
          filteredNagars.map((n, index) => {
            // Translate "Others" category
            const nagarName = n.nagar.toLowerCase() === 'others' ? t('caste.others') : n.nagar;

            return (
              <Card key={n.nagar} className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow" onClick={() => handleNagarClick(n)}>
                <div className="flex items-center justify-between">
                  <p className="font-semibold">{index + 1}. {nagarName}</p>
                  <div className="text-right font-bold text-lg">{n.count}</div>
                </div>
              </Card>
            );
          })
        )}

        {!loading && !initialLoad && filteredNagars.length === 0 && (
          <div className="text-center py-12">
            <p className="text-muted-foreground">No nagars found</p>
          </div>
        )}
      </div>
    </div>
  );
};

export default NagarWiseView;
