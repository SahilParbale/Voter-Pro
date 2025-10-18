import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search, Mic } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { useVoiceRecognition } from '@/hooks/useVoiceRecognition';

interface CasteWiseViewProps {
  onBack: () => void;
  onCasteSelect: (caste: string, voters: any[]) => void;
}

const CasteWiseView = ({ onBack, onCasteSelect }: CasteWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [castes, setCastes] = useState<{ caste: string; count: number }[]>([]);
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

        const casteGroups: { [key: string]: { caste: string; count: number } } = {};
        voters.forEach((voter: any) => {
          const caste = (voter.caste || '').trim();
          const casteKey = caste || 'Others';
          const key = casteKey.toLowerCase();
          
          if (!casteGroups[key]) {
            casteGroups[key] = { caste: casteKey, count: 0 };
          }
          casteGroups[key].count++;
        });

        setCastes(Object.values(casteGroups).sort((a, b) => b.count - a.count));
      } catch (err) {
        console.error('Failed to fetch voters for caste grouping:', err);
        toast({ title: 'Error', description: 'Could not load caste data.', variant: 'destructive' });
      } finally {
        setLoading(false);
      }
    };

    fetchVoters();
  }, []);

  const filteredCastes = useMemo(() =>
    castes.filter(c =>
      c.caste.toLowerCase().includes(searchTerm.toLowerCase())
    ), [castes, searchTerm]
  );

  const { isListening, startListening, isSupported } = useVoiceRecognition({
    onResult: (transcript) => setSearchTerm(transcript),
    lang: t('language.code') || 'en-US',
  });

  const handleCasteClick = (casteData: { caste: string }) => {
    const votersForCaste = allVoters.filter(voter => {
      const vCaste = (voter.caste || '').trim();
      if (casteData.caste === 'Others') {
        return !vCaste; // Show voters with empty or null caste
      }
      return vCaste.toLowerCase() === casteData.caste.toLowerCase();
    });
    onCasteSelect(casteData.caste, votersForCaste);
  };

  return (
    <div className="min-h-screen bg-background">
      <div className="bg-gradient-to-r from-primary to-primary-glow text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.caste')}</h1>
        </div>
        <div className="relative">
          <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-primary-foreground/60" />
          <Input placeholder="Search caste..." value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10 pr-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
          {isSupported && (
            <Button size="sm" variant="ghost" className={`absolute right-1 top-1/2 transform -translate-y-1/2 text-primary-foreground ${isListening ? 'animate-pulse text-destructive' : ''}`} onClick={startListening}>
              <Mic className="w-4 h-4" />
            </Button>
          )}
        </div>
      </div>
      <div className="p-4 space-y-3">
        {loading ? <p>Loading...</p> : filteredCastes.map((c, index) => (
          <Card key={c.caste} className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow" onClick={() => handleCasteClick(c)}>
            <div className="flex items-center justify-between">
              <p className="font-semibold">{index + 1}. {c.caste}</p>
              <div className="text-right font-bold text-lg">{c.count}</div>
            </div>
          </Card>
        ))}
      </div>
    </div>
  );
};

export default CasteWiseView;