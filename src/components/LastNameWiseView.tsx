import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { ArrowLeft, Search, Mic } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { VoiceInput } from '@/components/VoiceInput';
import { getCachedData, setCachedData } from '@/utils/dataCache';

interface LastNameWiseViewProps {
  onBack: () => void;
  onLastNameSelect: (lastName: string, voters: any[]) => void;
}

const LastNameWiseView = ({ onBack, onLastNameSelect }: LastNameWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [lastNames, setLastNames] = useState<any[]>([]);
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
      const cacheKey = 'lastnames-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setLastNames(cached.lastNames);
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

        const lastNameGroups: { [key: string]: { id: string; lastName: string; count: number } } = {};
        voters.forEach((voter: any) => {
          const fullName = (voter.applicant_full_name || voter.applicant_full_name_l1 || '').trim();
          const lastName = fullName.split(' ').pop() || '';
          if (lastName) {
            const key = lastName.toLowerCase();
            if (!lastNameGroups[key]) {
              lastNameGroups[key] = { id: lastName, lastName: lastName, count: 0 };
            }
            lastNameGroups[key].count++;
          }
        });

        const sortedLastNames = Object.values(lastNameGroups).sort((a: any, b: any) => b.count - a.count);
        setLastNames(sortedLastNames);

        setCachedData(cacheKey, { lastNames: sortedLastNames, allVoters: voters });
      } catch (err) {
        console.error('Failed to fetch voters for lastname grouping:', err);
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchVoters();
  }, []);

  const filteredLastNames = useMemo(() => {
    if (!lastNames) return [];

    return lastNames.filter(ln => {
      const searchTermMatch = ln.lastName.toLowerCase().includes(searchTerm.toLowerCase());
      if (!searchTermMatch) return false;

      if (selectedAcNo === 'all') return true;

      return allVoters.some(voter => {
        const vFullName = (voter.applicant_full_name || voter.applicant_full_name_l1 || '').trim();
        const vLastName = (vFullName.split(' ').pop() || '').toLowerCase();
        return vLastName === ln.lastName.toLowerCase() && voter.part_no?.toString().trim() === selectedAcNo;
      });
    });
  }, [lastNames, searchTerm, selectedAcNo, allVoters]);



  const handleLastNameClick = (lastNameData: any) => {
    const votersForLastName = allVoters.filter(voter => {
      const vFullName = (voter.applicant_full_name || voter.applicant_full_name_l1 || '').trim();
      const vLastName = vFullName.split(' ').pop() || '';
      return vLastName.toLowerCase() === lastNameData.lastName.toLowerCase();
    });
    onLastNameSelect(lastNameData.id, votersForLastName);
  };

  return (
    <div className="min-h-screen bg-background flex flex-col">
      <div className="bg-primary text-primary-foreground p-4 sticky top-0 z-50 shadow-lg">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.lastname')}</h1>
        </div>
        <div className="space-y-2">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
            <VoiceInput
              placeholder="Search last name..."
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
      <div className="p-4 flex-1 overflow-y-auto">
        <div className="text-sm text-muted-foreground mb-4">
          Total: {loading && initialLoad ? '...' : filteredLastNames.length}
        </div>

        {loading && initialLoad ? (
          <div className="space-y-3">
            {Array.from({ length: 8 }).map((_, index) => (
              <Card key={`skeleton-${index}`} className="card-elevated p-4 border-border">
                <div className="flex items-center justify-between">
                  <Skeleton className="h-5 w-48" />
                  <Skeleton className="h-6 w-12" />
                </div>
              </Card>
            ))}
          </div>
        ) : (
          <div className="space-y-3">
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

        {!loading && !initialLoad && filteredLastNames.length === 0 && (
          <div className="text-center py-12">
            <p className="text-muted-foreground">No last names found</p>
          </div>
        )}
      </div>
    </div>
  );
};

export default LastNameWiseView;
