import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';

interface SocietyWiseViewProps {
  onBack: () => void;
  onSocietySelect: (society: string, voters: any[]) => void;
}

const SocietyWiseView = ({ onBack, onSocietySelect }: SocietyWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [societies, setSocieties] = useState<{ society: string; count: number }[]>([]);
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

        const societyGroups: { [key: string]: { society: string; count: number } } = {};
        voters.forEach((voter: any) => {
          const society = (voter.society || '').trim();
          const societyKey = society || 'Others';
          const key = societyKey.toLowerCase();
          
          if (!societyGroups[key]) {
            societyGroups[key] = { society: societyKey, count: 0 };
          }
          societyGroups[key].count++;
        });

        setSocieties(Object.values(societyGroups).sort((a, b) => b.count - a.count));
      } catch (err) {
        console.error('Failed to fetch voters for society grouping:', err);
        toast({ title: 'Error', description: 'Could not load society data.', variant: 'destructive' });
      } finally {
        setLoading(false);
      }
    };

    fetchVoters();
  }, []);

  const filteredSocieties = useMemo(() =>
    societies.filter(s =>
      s.society.toLowerCase().includes(searchTerm.toLowerCase())
    ), [societies, searchTerm]
  );

  const handleSocietyClick = (societyData: { society: string }) => {
    const votersForSociety = allVoters.filter(voter => {
      const vSociety = (voter.society || '').trim();
      if (societyData.society === 'Others') {
        return !vSociety; // Show voters with empty or null society
      }
      return vSociety.toLowerCase() === societyData.society.toLowerCase();
    });
    onSocietySelect(societyData.society, votersForSociety);
  };

  return (
    <div className="min-h-screen bg-background">
      <div className="bg-gradient-to-r from-primary to-primary-glow text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.society')}</h1>
        </div>
        <div className="relative">
          <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground" />
          <Input placeholder="Search society..." value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
        </div>
      </div>
      <div className="p-4 space-y-3">
        {loading ? <p>Loading...</p> : filteredSocieties.map((s, index) => (
          <Card key={s.society} className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow" onClick={() => handleSocietyClick(s)}>
            <div className="flex items-center justify-between">
              <p className="font-semibold">{index + 1}. {s.society}</p>
              <div className="text-right font-bold text-lg">{s.count}</div>
            </div>
          </Card>
        ))}
      </div>
    </div>
  );
};

export default SocietyWiseView;