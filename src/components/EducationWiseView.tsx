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
    const fetchEducations = async () => {
      const cacheKey = 'educations-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setEducations(cached.educations);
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

        const educationGroups: { [key: string]: { education: string; count: number } } = {};
        fetchedVoters.forEach((voter: any) => {
          const education = (voter.education || '').trim();
          const educationKey = education || 'Others';
          const key = educationKey.toLowerCase();

          if (!educationGroups[key]) {
            educationGroups[key] = { education: educationKey, count: 0 };
          }
          educationGroups[key].count++;
        });

        const sortedEducations = Object.values(educationGroups).sort((a, b) => b.count - a.count);
        setEducations(sortedEducations);

        setCachedData(cacheKey, { educations: sortedEducations, allVoters: fetchedVoters });
      } catch (err) {
        console.error('Failed to fetch educations:', err);
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchEducations();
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
                placeholder="Search by education level..."
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                className="w-full pl-12 h-12 bg-white/10 border-white/20 text-white placeholder:text-white/60 backdrop-blur-md focus:bg-white/20 rounded-xl"
              />
            </div>
            <Select value={selectedAcNo} onValueChange={setSelectedAcNo}>
              <SelectTrigger className="w-full h-12 bg-white/10 border-white/20 text-white backdrop-blur-md focus:bg-white/20 rounded-xl">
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
            {filteredEducations.map((education, index) => (
              <Card
                key={education.education}
                className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow"
                onClick={() => handleEducationClick(education)}
              >
                <div className="flex items-center justify-between">
                  <div className="flex-1">
                    <div className="flex items-center gap-2 mb-1">
                      <span className="font-bold text-lg">{index + 1}.</span>
                      <span className="font-semibold text-foreground">{education.education}</span>
                    </div>
                  </div>
                  <div className="text-right">
                    <span className="text-lg font-bold">{education.count}</span>
                    <span className="text-sm text-muted-foreground ml-1">voters</span>
                  </div>
                </div>
              </Card>
            ))}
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