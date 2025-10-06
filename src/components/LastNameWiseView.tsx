import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search, Mic } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { useVoiceRecognition } from '@/hooks/useVoiceRecognition';

interface LastNameWiseViewProps {
  onBack: () => void;
  onLastNameSelect: (lastName: string, voters: any[]) => void;
}

const LastNameWiseView = ({ onBack, onLastNameSelect }: LastNameWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [lastNames, setLastNames] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [allVoters, setAllVoters] = useState<any[]>([]);

  useEffect(() => {
    const fetchVoters = async () => {
      try {
        setLoading(true);
        
        const voters = [];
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
            voters.push(...data);
            page++;
          } else {
            hasMore = false;
          }
        }
        setAllVoters(voters);

        const lastNameGroups: { [key: string]: { id: string; lastName: string; count: number } } = {};
        voters.forEach((voter: any) => {
          const lastName = (voter.applicant_last_name || voter.applicant_last_name_l1 || '').trim();
          if (lastName) {
            const key = lastName.toLowerCase();
            if (!lastNameGroups[key]) {
              lastNameGroups[key] = { id: lastName, lastName: lastName, count: 0 };
            }
            lastNameGroups[key].count++;
          }
        });

        setLastNames(Object.values(lastNameGroups).sort((a: any, b: any) => a.lastName.localeCompare(b.lastName)));
      } catch (err) {
        console.error('Failed to fetch voters for lastname grouping:', err);
      } finally {
        setLoading(false);
      }
    };

    fetchVoters();
  }, []);

  const filteredLastNames = lastNames.filter(ln =>
    ln.lastName.toLowerCase().includes(searchTerm.toLowerCase())
  );

  const { isListening, startListening, isSupported } = useVoiceRecognition({
    onResult: (transcript) => setSearchTerm(transcript),
    lang: t('language.code') || 'en-US',
  });

  const handleLastNameClick = (lastNameData: any) => {
    const votersForLastName = allVoters.filter(voter => {
      const vLastName = (voter.applicant_last_name || voter.applicant_last_name_l1 || '').trim();
      return vLastName.toLowerCase() === lastNameData.lastName.toLowerCase();
    });
    onLastNameSelect(lastNameData.id, votersForLastName);
  };

  return (
    <div className="min-h-screen bg-background">
      <div className="bg-gradient-to-r from-primary to-primary-glow text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.lastname')}</h1>
        </div>
        <div className="relative">
          <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-primary-foreground/60" />
          <Input placeholder="Search last name..." value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10 pr-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
          {isSupported && (
            <Button size="sm" variant="ghost" className={`absolute right-1 top-1/2 transform -translate-y-1/2 text-primary-foreground ${isListening ? 'animate-pulse text-red-400' : ''}`} onClick={startListening}>
              <Mic className="w-4 h-4" />
            </Button>
          )}
        </div>
      </div>
      <div className="p-4">
        {loading ? <p>Loading...</p> : (
          <div className="space-y-3">
            <div className="text-sm text-muted-foreground mb-4">Total: {filteredLastNames.length}</div>
            {filteredLastNames.map((ln, index) => (
              <Card key={ln.id} className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow" onClick={() => handleLastNameClick(ln)}>
                <div className="flex items-center justify-between">
                  <div className="flex-1">
                    <p className="font-semibold">{index + 1}. {ln.lastName}</p>
                  </div>
                  <div className="text-right font-bold text-lg">{ln.count}</div>
                </div>
              </Card>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};

export default LastNameWiseView;