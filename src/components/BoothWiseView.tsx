import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { VoiceInput } from '@/components/VoiceInput';

interface BoothWiseViewProps {
  onBack: () => void;
  onBoothSelect: (boothId: string, voters: any[]) => void;
}

const BoothWiseView = ({ onBack, onBoothSelect }: BoothWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [booths, setBooths] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    const fetchBooths = async () => {
      try {
        setLoading(true);
        const allVoters = [];
        const pageSize = 1000;
        let page = 0;
        let hasMore = true;

        while (hasMore) {
          const { data, error } = await supabase
            .from('voters')
            .select('ac_no, part_no')
            .not('ac_no', 'is', null).not('part_no', 'is', null)
            .range(page * pageSize, (page + 1) * pageSize - 1);

          if (error) throw error;

          if (data && data.length > 0) {
            allVoters.push(...data);
            page++;
          } else {
            hasMore = false;
          }
        }

        // Group by booth (ac_no-part_no combination)
        const boothGroups: any = {};
        allVoters.forEach((voter: any) => {
          const boothKey = `${voter.ac_no}-${voter.part_no}`;
          if (!boothGroups[boothKey]) {
            boothGroups[boothKey] = {
              id: boothKey,
              ac_no: voter.ac_no,
              part_no: voter.part_no,
              address: voter.booth_address || voter.booth_address_l1 || '',
              addressEn: voter.booth_address_l1 || '',
              addressMr: voter.booth_address || '',
              count: 0
            };
          }
          boothGroups[boothKey].count++;
        });

        setBooths(Object.values(boothGroups).sort((a: any, b: any) => a.id.localeCompare(b.id)));
      } catch (err) {
        console.error('Failed to fetch booths:', err);
      } finally {
        setLoading(false);
      }
    };

    fetchBooths();
  }, []);

  const filteredBooths = booths.filter(booth => {
    const term = searchTerm.toLowerCase();
    return booth.address.toLowerCase().includes(term) ||
      (booth.addressEn && booth.addressEn.toLowerCase().includes(term)) ||
      (booth.addressMr && booth.addressMr.toLowerCase().includes(term)) ||
      booth.id.includes(searchTerm);
  });

  const handleBoothClick = async (booth: any) => {
    try {
      setLoading(true);
      const allBoothVoters = [];
      const pageSize = 1000;
      let page = 0;
      let hasMore = true;

      while (hasMore) {
        const { data, error } = await supabase
          .from('voters')
          .select('*')
          .eq('ac_no', booth.ac_no)
          .eq('part_no', booth.part_no)
          .range(page * pageSize, (page + 1) * pageSize - 1);

        if (error) throw error;

        if (data && data.length > 0) {
          allBoothVoters.push(...data);
          page++;
        } else {
          hasMore = false;
        }
      }

      onBoothSelect(booth.id, allBoothVoters);
    } catch (err) {
      console.error('Failed to fetch booth voters:', err);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-background">
      <div className="bg-primary text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button
            variant="ghost"
            size="sm"
            onClick={onBack}
            className="text-primary-foreground hover:bg-white/10"
          >
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.booth')}</h1>
        </div>

        <div className="space-y-3">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
            <VoiceInput
              placeholder={t('placeholder.searchBooth')}
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="pl-10 h-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60"
            />
          </div>
        </div>
      </div>

      <div className="p-4">
        <div className="text-sm text-muted-foreground mb-4">
          {t('stats.total')}: {filteredBooths.length}
        </div>

        <div className="space-y-3">
          {filteredBooths.map((booth, index) => (
            <Card
              key={booth.id}
              className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow"
              onClick={() => handleBoothClick(booth)}
            >
              <div className="flex items-center justify-between">
                <div className="flex-1">
                  <div className="flex items-center gap-2 mb-1">
                    <span className="font-bold text-lg">{index + 1}</span>
                    <span className="text-sm text-muted-foreground">
                      {booth.part_no}
                    </span>
                  </div>
                  <p className="text-sm">{booth.address}</p>
                </div>
                <div className="text-right">
                  <span className="text-lg font-bold">{booth.count}</span>
                </div>
              </div>
            </Card>
          ))}
        </div>
      </div>
    </div>
  );
};

export default BoothWiseView;