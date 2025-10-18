import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';

interface NagarWiseViewProps {
  onBack: () => void;
  onNagarSelect: (nagar: string, voters: any[]) => void;
}

const NagarWiseView = ({ onBack, onNagarSelect }: NagarWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [nagars, setNagars] = useState<{ nagar: string; count: number }[]>([]);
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

        const nagarGroups: { [key: string]: { nagar: string; count: number } } = {};
        voters.forEach((voter: any) => {
          const nagar = (voter.nagar || '').trim();
          const nagarKey = nagar || 'Others';
          const key = nagarKey.toLowerCase();
          
          if (!nagarGroups[key]) {
            nagarGroups[key] = { nagar: nagarKey, count: 0 };
          }
          nagarGroups[key].count++;
        });

        setNagars(Object.values(nagarGroups).sort((a, b) => b.count - a.count));
      } catch (err) {
        console.error('Failed to fetch voters for nagar grouping:', err);
        toast({ title: 'Error', description: 'Could not load nagar data.', variant: 'destructive' });
      } finally {
        setLoading(false);
      }
    };

    fetchVoters();
  }, []);

  const filteredNagars = useMemo(() =>
    nagars.filter(n =>
      n.nagar.toLowerCase().includes(searchTerm.toLowerCase())
    ), [nagars, searchTerm]
  );

  const handleNagarClick = (nagarData: { nagar: string }) => {
    const votersForNagar = allVoters.filter(voter => {
      const vNagar = (voter.nagar || '').trim();
      if (nagarData.nagar === 'Others') {
        return !vNagar; // Show voters with empty or null nagar
      }
      return vNagar.toLowerCase() === nagarData.nagar.toLowerCase();
    });
    onNagarSelect(nagarData.nagar, votersForNagar);
  };

  return (
    <div className="min-h-screen bg-background">
      <div className="bg-gradient-to-r from-primary to-primary-glow text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.nagar')}</h1>
        </div>
        <div className="relative">
          <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground" />
          <Input placeholder="Search nagar..." value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
        </div>
      </div>
      <div className="p-4 space-y-3">
        {loading ? <p>Loading...</p> : filteredNagars.map((n, index) => (
          <Card key={n.nagar} className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow" onClick={() => handleNagarClick(n)}>
            <div className="flex items-center justify-between">
              <p className="font-semibold">{index + 1}. {n.nagar}</p>
              <div className="text-right font-bold text-lg">{n.count}</div>
            </div>
          </Card>
        ))}
      </div>
    </div>
  );
};

export default NagarWiseView;