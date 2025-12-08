import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { ArrowLeft, Search, GraduationCap } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { getCachedData, setCachedData } from '@/utils/dataCache';
import { VoiceInput } from '@/components/VoiceInput';

interface EducationWiseViewProps {
  onBack: () => void;
  onEducationSelect: (education: string, voters: any[]) => void;
}

const EducationWiseView = ({ onBack, onEducationSelect }: EducationWiseViewProps) => {
  const { t, language } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [educations, setEducations] = useState<any[]>([]);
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
    const fetchEducation = async () => {
      const cacheKey = 'education-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setEducations(cached.education); // Changed to setEducations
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

        const { data, error } = await supabase.rpc('get_education_counts');

        if (error) {
          console.error('RPC error, using fallback:', error);
          const { data: fallbackData, error: fallbackError } = await supabase
            .from('voters')
            .select('education, part_no')
            .not('education', 'is', null)
            .neq('education', '')
            .limit(5000);

          if (fallbackError) throw fallbackError;

          const educationGroups: { [key: string]: { education: string; count: number } } = {};
          (fallbackData || []).forEach((voter: any) => {
            const edu = (voter.education || '').trim();
            const eduKey = edu || 'Unknown';
            const key = eduKey.toLowerCase();
            if (!educationGroups[key]) {
              educationGroups[key] = { education: eduKey, count: 0 };
            }
            educationGroups[key].count++;
          });

          const sortedEducation = Object.values(educationGroups).sort((a, b) => b.count - a.count);
          setEducations(sortedEducation); // Changed to setEducations
          setAllVoters(fallbackData || []);
          setCachedData(cacheKey, { education: sortedEducation, allVoters: fallbackData || [] });
          setLoading(false);
          setInitialLoad(false);
          return;
        }

        const uniqueAcNumbers = Array.from(
          new Set((data || []).map((row: any) => row.part_no).filter(Boolean))
        ).sort((a: string, b: string) => a.localeCompare(b, undefined, { numeric: true }));
        setAcNumbers(uniqueAcNumbers as string[]);

        const educationGroups: { [key: string]: any } = {};
        (data || []).forEach((row: any) => {
          const eduKey = row.education || 'Unknown';
          const key = eduKey.toLowerCase();
          if (!educationGroups[key]) {
            educationGroups[key] = { education: eduKey, count: 0, partNos: new Set() };
          }
          educationGroups[key].count += Number(row.voter_count || 1);
          if (row.part_no) educationGroups[key].partNos.add(row.part_no);
        });

        const sortedEducation = Object.values(educationGroups)
          .map(e => ({ ...e, partNos: Array.from(e.partNos) }))
          .sort((a: any, b: any) => b.count - a.count);
        setEducations(sortedEducation); // Changed to setEducations

        const minimalVoters = (data || []).map((row: any) => ({ education: row.education, part_no: row.part_no }));
        setAllVoters(minimalVoters);
        setCachedData(cacheKey, { education: sortedEducation, allVoters: minimalVoters });
      } catch (err) {
        console.error('Failed to fetch education:', err);
        toast({ title: 'Error', description: 'Could not load education data.', variant: 'destructive' });
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchEducation();
  }, []);

  const filteredEducations = useMemo(() => {
    if (!educations) return [];

    return educations.filter(education => {
      const searchTermMatch = education.education.toLowerCase().includes(searchTerm.toLowerCase());
      if (!searchTermMatch) return false;

      if (selectedAcNo === 'all') return true;

      return allVoters.some(voter => {
        const vEducation = (voter.education || '').trim();
        const educationKey = vEducation || 'Others';
        return educationKey.toLowerCase() === education.education.toLowerCase() && voter.part_no?.toString().trim() === selectedAcNo;
      });
    });
  }, [educations, searchTerm, selectedAcNo, allVoters]);

  const handleEducationClick = (educationData: { education: string }) => {
    const votersForEducation = allVoters.filter(voter => {
      const vEducation = (voter.education || '').trim();
      if (educationData.education === 'Others') {
        return !vEducation;
      }
      return vEducation.toLowerCase() === educationData.education.toLowerCase();
    });
    onEducationSelect(educationData.education, votersForEducation);
  };

  return (
    <div className="min-h-screen bg-background flex flex-col">
      <div className="app-header safe-area-inset-top sticky top-0 z-50 shadow-lg">
        <div className="p-5 pb-6">
          <div className="flex items-center gap-3 mb-4">
            <Button variant="glass" size="icon" onClick={onBack}>
              <ArrowLeft className="w-5 h-5" />
            </Button>
            <div>
              <h1 className="text-2xl font-bold text-white">{t('reports.education')}</h1>
              <p className="text-white/80 text-sm">Browse voters by education level</p>
            </div>
          </div>

          <div className="space-y-2">
            <div className="flex-1 relative">
              <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-white/60 z-10" />
              <VoiceInput
                placeholder={t('placeholder.searchEducation')}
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
            {filteredEducations.map((education, index) => {
              // Translate "Others" category
              const educationName = education.education.toLowerCase() === 'others' || education.education.toLowerCase() === 'unknown' ? t('caste.others') : education.education;

              return (
                <Card
                  key={education.education}
                  className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow"
                  onClick={() => handleEducationClick(education)}
                >
                  <div className="flex items-center justify-between">
                    <div className="flex-1">
                      <div className="flex items-center gap-2 mb-1">
                        <span className="font-bold text-lg">{index + 1}.</span>
                        <span className="font-semibold text-foreground">{educationName}</span>
                      </div>
                    </div>
                    <div className="text-right">
                      <span className="text-lg font-bold">{education.count}</span>
                      <span className="text-sm text-muted-foreground ml-1">voters</span>
                    </div>
                  </div>
                </Card>
              );
            })}
          </div>
        )}

        {filteredEducations.length === 0 && !loading && !initialLoad && (
          <div className="text-center py-8">
            <GraduationCap className="w-12 h-12 text-muted-foreground mx-auto mb-4" />
            <p className="text-muted-foreground">No education levels found</p>
          </div>
        )}
      </div>
    </div>
  );
};

export default EducationWiseView;