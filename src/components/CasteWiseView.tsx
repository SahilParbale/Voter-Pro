import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { ArrowLeft, Search, Mic } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { VoiceInput } from '@/components/VoiceInput';
import { getCachedData, setCachedData } from '@/utils/dataCache';

interface CasteWiseViewProps {
  onBack: () => void;
  onCasteSelect: (caste: string, voters: any[]) => void;
}

const CasteWiseView = ({ onBack, onCasteSelect }: CasteWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [castes, setCastes] = useState<{ caste: string; count: number }[]>([]);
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
    const fetchVoters = async () => {
      const cacheKey = 'castes-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setCastes(cached.castes);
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

        const voters = [];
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
            voters.push(...data);
            page++;
          } else {
            hasMore = false;
          }
        }
        setAllVoters(voters);

        const uniqueAcNumbers = extractAcNumbers(voters);
        setAcNumbers(uniqueAcNumbers);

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

        const sortedCastes = Object.values(casteGroups).sort((a, b) => b.count - a.count);
        setCastes(sortedCastes);

        setCachedData(cacheKey, { castes: sortedCastes, allVoters: voters });
      } catch (err) {
        console.error('Failed to fetch voters for caste grouping:', err);
        toast({ title: 'Error', description: 'Could not load caste data.', variant: 'destructive' });
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchVoters();
  }, []);

  const filteredCastes = useMemo(() => {
    if (!castes) return [];

    return castes.filter(c => {
      const searchTermMatch = c.caste.toLowerCase().includes(searchTerm.toLowerCase());
      if (!searchTermMatch) return false;

      if (selectedAcNo === 'all') return true;

      return allVoters.some(voter => {
        const vCaste = (voter.caste || '').trim();
        const casteKey = vCaste || 'Others';
        return casteKey.toLowerCase() === c.caste.toLowerCase() && voter.part_no?.toString().trim() === selectedAcNo;
      });
    });
  }, [castes, searchTerm, selectedAcNo, allVoters]);



  const handleCasteClick = (casteData: { caste: string }) => {
    const votersForCaste = allVoters.filter(voter => {
      const vCaste = (voter.caste || '').trim();
      if (casteData.caste === 'Others') {
        return !vCaste;
      }
      return vCaste.toLowerCase() === casteData.caste.toLowerCase();
    });
    onCasteSelect(casteData.caste, votersForCaste);
  };

  return (
    <div className="min-h-screen bg-background flex flex-col">
      <div className="bg-primary text-primary-foreground p-4 sticky top-0 z-50 shadow-lg">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.caste')}</h1>
        </div>
        <div className="space-y-2">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
            <VoiceInput
              placeholder="Search caste..."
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
          filteredCastes.map((c, index) => (
            <Card key={c.caste} className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow" onClick={() => handleCasteClick(c)}>
              <div className="flex items-center justify-between">
                <p className="font-semibold">{index + 1}. {c.caste}</p>
                <div className="text-right font-bold text-lg">{c.count}</div>
              </div>
            </Card>
          ))
        )}

        {!loading && !initialLoad && filteredCastes.length === 0 && (
          <div className="text-center py-12">
            <p className="text-muted-foreground">No castes found</p>
          </div>
        )}
      </div>
    </div>
  );
};

export default CasteWiseView;
