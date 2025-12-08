import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { ArrowLeft, Search, Briefcase } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { getCachedData, setCachedData } from '@/utils/dataCache';
import { VoiceInput } from '@/components/VoiceInput';

interface ProfessionWiseViewProps {
  onBack: () => void;
  onProfessionSelect: (profession: string, voters: any[]) => void;
}

const ProfessionWiseView = ({ onBack, onProfessionSelect }: ProfessionWiseViewProps) => {
  const { t, language } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [professions, setProfessions] = useState<any[]>([]);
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
    const fetchProfessions = async () => {
      const cacheKey = 'professions-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setProfessions(cached.professions);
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

        const { data, error } = await supabase.rpc('get_profession_counts');

        if (error) {
          console.error('RPC error, using fallback:', error);
          const { data: fallbackData, error: fallbackError } = await supabase
            .from('voters')
            .select('profession, part_no')
            .not('profession', 'is', null)
            .neq('profession', '')
            .limit(5000);

          if (fallbackError) throw fallbackError;

          const professionGroups: { [key: string]: { profession: string; count: number } } = {};
          (fallbackData || []).forEach((voter: any) => {
            const prof = (voter.profession || '').trim();
            const profKey = prof || 'Unknown';
            const key = profKey.toLowerCase();
            if (!professionGroups[key]) {
              professionGroups[key] = { profession: profKey, count: 0 };
            }
            professionGroups[key].count++;
          });

          const sortedProfessions = Object.values(professionGroups).sort((a, b) => b.count - a.count);
          setProfessions(sortedProfessions);
          setAllVoters(fallbackData || []);
          setCachedData(cacheKey, { professions: sortedProfessions, allVoters: fallbackData || [] });
          setLoading(false);
          setInitialLoad(false);
          return;
        }

        const uniqueAcNumbers = Array.from(
          new Set((data || []).map((row: any) => row.part_no).filter(Boolean))
        ).sort((a: string, b: string) => a.localeCompare(b, undefined, { numeric: true }));
        setAcNumbers(uniqueAcNumbers as string[]);

        const professionGroups: { [key: string]: any } = {};
        (data || []).forEach((row: any) => {
          const profKey = row.profession || 'Unknown';
          const key = profKey.toLowerCase();
          if (!professionGroups[key]) {
            professionGroups[key] = { profession: profKey, count: 0, partNos: new Set() };
          }
          professionGroups[key].count += Number(row.voter_count || 1);
          if (row.part_no) professionGroups[key].partNos.add(row.part_no);
        });

        const sortedProfessions = Object.values(professionGroups)
          .map(p => ({ ...p, partNos: Array.from(p.partNos) }))
          .sort((a: any, b: any) => b.count - a.count);
        setProfessions(sortedProfessions);

        const minimalVoters = (data || []).map((row: any) => ({ profession: row.profession, part_no: row.part_no }));
        setAllVoters(minimalVoters);
        setCachedData(cacheKey, { professions: sortedProfessions, allVoters: minimalVoters });
      } catch (err) {
        console.error('Failed to fetch professions:', err);
        toast({ title: 'Error', description: 'Could not load profession data.', variant: 'destructive' });
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchProfessions();
  }, []);

  const filteredProfessions = useMemo(() => {
    if (!professions) return [];

    return professions.filter(profession => {
      const searchTermMatch = profession.profession.toLowerCase().includes(searchTerm.toLowerCase());
      if (!searchTermMatch) return false;

      if (selectedAcNo === 'all') return true;

      return allVoters.some(voter => {
        const vProfession = (voter.profession || '').trim();
        const professionKey = vProfession || 'Others';
        return professionKey.toLowerCase() === profession.profession.toLowerCase() && voter.part_no?.toString().trim() === selectedAcNo;
      });
    });
  }, [professions, searchTerm, selectedAcNo, allVoters]);

  const handleProfessionClick = (professionData: { profession: string }) => {
    const votersForProfession = allVoters.filter(voter => {
      const vProfession = (voter.profession || '').trim();
      if (professionData.profession === 'Others') {
        return !vProfession;
      }
      return vProfession.toLowerCase() === professionData.profession.toLowerCase();
    });
    onProfessionSelect(professionData.profession, votersForProfession);
  };

  return (
    <div className="min-h-screen bg-background flex flex-col">
      <div className="app-header safe-area-inset-top sticky top-0 z-50 shadow-lg">
        <div className="p-5 pb-6">
          <div className="flex items-center gap-3 mb-4">
            <Button
              variant="glass"
              size="icon"
              onClick={onBack}
            >
              <ArrowLeft className="w-5 h-5" />
            </Button>
            <div>
              <h1 className="text-2xl font-bold text-white">{t('reports.profession')}</h1>
              <p className="text-white/80 text-sm">Browse voters by profession</p>
            </div>
          </div>

          <div className="space-y-2">
            <div className="flex-1 relative">
              <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-white/60 z-10" />
              <VoiceInput
                placeholder={t('placeholder.searchProfession')}
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                className="w-full pl-12 h-12 bg-white/10 border-white/20 text-white placeholder:text-white/60 backdrop-blur-md focus:bg-white/20 rounded-xl"
              />
            </div>
            <Select value={selectedAcNo} onValueChange={setSelectedAcNo}>
              <SelectTrigger className="w-full h-12 bg-white/10 border-white/20 text-white backdrop-blur-md focus:bg-white/20 rounded-xl">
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
      </div>

      <div className="p-4 flex-1 overflow-y-auto">
        {loading && initialLoad ? (
          <div className="space-y-3">
            {Array.from({ length: 8 }).map((_, index) => (
              <Card key={`skeleton-${index}`} className="card-elevated p-4 border-border">
                <div className="flex items-center justify-between">
                  <div className="flex-1">
                    <div className="flex items-center gap-2 mb-2">
                      <Skeleton className="h-6 w-6" />
                      <Skeleton className="h-5 w-48" />
                    </div>
                  </div>
                  <div className="text-right">
                    <Skeleton className="h-6 w-12" />
                  </div>
                </div>
              </Card>
            ))}
          </div>
        ) : (
          <div className="space-y-3">
            {filteredProfessions.map((profession, index) => {
              // Translate "Others" category
              const professionName = profession.profession.toLowerCase() === 'others' || profession.profession.toLowerCase() === 'unknown' ? t('caste.others') : profession.profession;

              return (
                <Card
                  key={profession.profession}
                  className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow"
                  onClick={() => handleProfessionClick(profession)}
                >
                  <div className="flex items-center justify-between">
                    <div className="flex-1">
                      <div className="flex items-center gap-2 mb-1">
                        <span className="font-bold text-lg">{index + 1}.</span>
                        <span className="font-semibold text-foreground">{professionName}</span>
                      </div>
                    </div>
                    <div className="text-right">
                      <span className="text-lg font-bold">{profession.count}</span>
                      <span className="text-sm text-muted-foreground ml-1">voters</span>
                    </div>
                  </div>
                </Card>
              );
            })}
          </div>
        )}

        {filteredProfessions.length === 0 && !loading && !initialLoad && (
          <div className="text-center py-8">
            <Briefcase className="w-12 h-12 text-muted-foreground mx-auto mb-4" />
            <p className="text-muted-foreground">No professions found</p>
          </div>
        )}
      </div>
    </div>
  );
};

export default ProfessionWiseView;