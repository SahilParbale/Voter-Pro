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

interface SocietyWiseViewProps {
  onBack: () => void;
  onSocietySelect: (society: string, voters: any[]) => void;
}

const SocietyWiseView = ({ onBack, onSocietySelect }: SocietyWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [societies, setSocieties] = useState<{ society: string; count: number }[]>([]);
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
    const fetchSocieties = async () => {
      const cacheKey = 'societies-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setSocieties(cached.societies);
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

        const { data, error } = await supabase.rpc('get_society_counts');

        if (error) {
          console.error('RPC error, using fallback:', error);
          const { data: fallbackData, error: fallbackError } = await supabase
            .from('voters')
            .select('society, part_no')
            .not('society', 'is', null)
            .neq('society', '')
            .limit(5000);

          if (fallbackError) throw fallbackError;

          const societyGroups: { [key: string]: { society: string; count: number } } = {};
          (fallbackData || []).forEach((voter: any) => {
            const society = (voter.society || '').trim();
            const societyKey = society || 'Others';
            const key = societyKey.toLowerCase();
            if (!societyGroups[key]) {
              societyGroups[key] = { society: societyKey, count: 0 };
            }
            societyGroups[key].count++;
          });

          const sortedSocieties = Object.values(societyGroups).sort((a, b) => b.count - a.count);
          setSocieties(sortedSocieties);
          setAllVoters(fallbackData || []);
          setCachedData(cacheKey, { societies: sortedSocieties, allVoters: fallbackData || [] });
          setLoading(false);
          setInitialLoad(false);
          return;
        }

        const uniqueAcNumbers = Array.from(
          new Set((data || []).map((row: any) => row.part_no).filter(Boolean))
        ).sort((a: string, b: string) => a.localeCompare(b, undefined, { numeric: true }));
        setAcNumbers(uniqueAcNumbers as string[]);

        const societyGroups: { [key: string]: any } = {};
        (data || []).forEach((row: any) => {
          const societyKey = row.society || 'Others';
          const key = societyKey.toLowerCase();
          if (!societyGroups[key]) {
            societyGroups[key] = { society: societyKey, count: 0, partNos: new Set() };
          }
          societyGroups[key].count += Number(row.voter_count || 1);
          if (row.part_no) societyGroups[key].partNos.add(row.part_no);
        });

        const sortedSocieties = Object.values(societyGroups)
          .map(s => ({ ...s, partNos: Array.from(s.partNos) }))
          .sort((a: any, b: any) => b.count - a.count);
        setSocieties(sortedSocieties);

        const minimalVoters = (data || []).map((row: any) => ({ society: row.society, part_no: row.part_no }));
        setAllVoters(minimalVoters);
        setCachedData(cacheKey, { societies: sortedSocieties, allVoters: minimalVoters });
      } catch (err) {
        console.error('Failed to fetch societies:', err);
        toast({ title: 'Error', description: 'Could not load society data.', variant: 'destructive' });
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchSocieties();
  }, []);

  const filteredSocieties = useMemo(() => {
    if (!societies) return [];

    return societies.filter(s => {
      const searchTermMatch = s.society.toLowerCase().includes(searchTerm.toLowerCase());
      if (!searchTermMatch) return false;

      if (selectedAcNo === 'all') return true;

      return allVoters.some(voter => {
        const vSociety = (voter.society || '').trim();
        const societyKey = vSociety || 'Others';
        return societyKey.toLowerCase() === s.society.toLowerCase() && voter.part_no?.toString().trim() === selectedAcNo;
      });
    });
  }, [societies, searchTerm, selectedAcNo, allVoters]);

  const handleSocietyClick = (societyData: { society: string }) => {
    const votersForSociety = allVoters.filter(voter => {
      const vSociety = (voter.society || '').trim();
      if (societyData.society === 'Others') {
        return !vSociety;
      }
      return vSociety.toLowerCase() === societyData.society.toLowerCase();
    });
    onSocietySelect(societyData.society, votersForSociety);
  };

  return (
    <div className="min-h-screen bg-background flex flex-col">
      <div className="bg-primary text-primary-foreground p-4 sticky top-0 z-50 shadow-lg">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.society')}</h1>
        </div>
        <div className="space-y-2">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
            <VoiceInput
              placeholder={t('placeholder.searchSociety')}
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
          filteredSocieties.map((s, index) => {
            // Translate "Others" category
            const societyName = s.society.toLowerCase() === 'others' ? t('caste.others') : s.society;

            return (
              <Card key={s.society} className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow" onClick={() => handleSocietyClick(s)}>
                <div className="flex items-center justify-between">
                  <p className="font-semibold">{index + 1}. {societyName}</p>
                  <div className="text-right font-bold text-lg">{s.count}</div>
                </div>
              </Card>
            );
          })
        )}

        {!loading && !initialLoad && filteredSocieties.length === 0 && (
          <div className="text-center py-12">
            <p className="text-muted-foreground">No societies found</p>
          </div>
        )}
      </div>
    </div>
  );
};

export default SocietyWiseView;
