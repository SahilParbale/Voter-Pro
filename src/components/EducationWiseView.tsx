import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search, GraduationCap } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';

interface EducationWiseViewProps {
  onBack: () => void;
  onEducationSelect: (education: string, voters: any[]) => void;
}

const EducationWiseView = ({ onBack, onEducationSelect }: EducationWiseViewProps) => {
  const { t, language } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [educations, setEducations] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [allVoters, setAllVoters] = useState<any[]>([]);

  useEffect(() => {
    const fetchEducations = async () => {
      try {
        setLoading(true);
        
        const allVoters = [];
        const pageSize = 1000;
        let page = 0;
        let hasMore = true;

        while(hasMore) {
          const { data, error } = await supabase
            .from('voters')
            .select('*')
            .range(page * pageSize, (page + 1) * pageSize - 1);

          if (error) throw error;

          if (data && data.length > 0) {
            allVoters.push(...data);
            page++;
          } else {
            hasMore = false;
          }
        }

        // Group by education
        const educationGroups: { [key: string]: { education: string; count: number } } = {};
        allVoters.forEach((voter: any) => {
          const education = (voter.education || '').trim();
          const educationKey = education || 'Others'; // Assign 'Others' if education is missing
          const key = educationKey.toLowerCase();
          
          if (!educationGroups[key]) {
            educationGroups[key] = { education: educationKey, count: 0 };
          }
          educationGroups[key].count++;
        });

        const sortedEducations = Object.values(educationGroups).sort((a, b) => b.count - a.count);
        setEducations(sortedEducations);
        setAllVoters(allVoters);
      } catch (err) {
        console.error('Failed to fetch educations:', err);
      } finally {
        setLoading(false);
      }
    };

    fetchEducations();
  }, []);

  const filteredEducations = educations.filter(education =>
    education.education.toLowerCase().includes(searchTerm.toLowerCase())
  );

  const handleEducationClick = (educationData: { education: string }) => {
    const votersForEducation = allVoters.filter(voter => {
      const vEducation = (voter.education || '').trim();
      if (educationData.education === 'Others') {
        return !vEducation; // Show voters with empty or null education
      }
      return vEducation.toLowerCase() === educationData.education.toLowerCase();
    });
    onEducationSelect(educationData.education, votersForEducation);
  };

  return (
    <div className="min-h-screen bg-background">
      {/* Header */}
      <div className="app-header safe-area-inset-top">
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
              <h1 className="text-2xl font-bold text-white">{t('reports.education')}</h1>
              <p className="text-white/80 text-sm">Browse voters by education level</p>
            </div>
          </div>

          {/* Search Bar */}
          <div className="relative">
            <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-white/60" />
            <Input
              type="text"
              placeholder="Search by education level..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="w-full pl-12 h-12 bg-white/10 border-white/20 text-white placeholder:text-white/60 backdrop-blur-md focus:bg-white/20 rounded-xl"
            />
          </div>
        </div>
      </div>

      <div className="p-4">
        {loading ? (
          <div className="flex items-center justify-center py-12">
            <div className="w-8 h-8 border-4 border-primary border-t-transparent rounded-full animate-spin"></div>
            <p className="ml-3 text-muted-foreground">Loading education levels...</p>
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

        {filteredEducations.length === 0 && !loading && (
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
