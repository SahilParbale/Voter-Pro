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
    const fetchLastNames = async () => {
      const cacheKey = 'lastnames-list';
      const cached = getCachedData(cacheKey);
      if (cached) {
        setLastNames(cached.lastNames);
        setAcNumbers(cached.acNumbers || []);
        setLoading(false);
        setInitialLoad(false);
        return;
      }

      try {
        setLoading(true);
        setInitialLoad(true);

        // Use optimized RPC function
        const { data, error } = await supabase.rpc('get_lastname_counts');

        if (error) {
          console.error('RPC error, using fallback:', error);
          // Fallback: limited direct query
          const { data: fallbackData, error: fallbackError } = await supabase
            .from('voters')
            .select('applicant_full_name, applicant_full_name_l1, part_no')
            .limit(5000);

          if (fallbackError) throw fallbackError;

          // Process fallback data
          const lastNameGroups: { [key: string]: any } = {};
          (fallbackData || []).forEach((voter: any) => {
            const fullName = (voter.applicant_full_name || voter.applicant_full_name_l1 || '').trim();
            const lastName = fullName.split(' ').pop() || '';
            if (lastName) {
              const key = lastName.toLowerCase();
              if (!lastNameGroups[key]) {
                lastNameGroups[key] = { lastName, count: 0, partNos: new Set() };
              }
              lastNameGroups[key].count++;
              if (voter.part_no) lastNameGroups[key].partNos.add(voter.part_no);
            }
          });

          const sortedLastNames = Object.values(lastNameGroups)
            .map((ln: any) => ({ ...ln, partNos: Array.from(ln.partNos) }))
            .sort((a: any, b: any) => b.count - a.count);
          setLastNames(sortedLastNames);
          setCachedData(cacheKey, { lastNames: sortedLastNames, acNumbers: [] });
          setLoading(false);
          setInitialLoad(false);
          return;
        }

        // Process RPC data
        const uniqueAcNumbers = Array.from(
          new Set((data || []).map((row: any) => row.part_no).filter(Boolean))
        ).sort((a: string, b: string) => a.localeCompare(b, undefined, { numeric: true }));

        setAcNumbers(uniqueAcNumbers as string[]);

        // Group by last name
        const lastNameGroups: { [key: string]: any } = {};
        (data || []).forEach((row: any) => {
          const lastName = row.last_name || '';
          if (lastName) {
            const key = lastName.toLowerCase();
            if (!lastNameGroups[key]) {
              lastNameGroups[key] = {
                id: lastName,
                lastName: lastName,
                lastNameEn: row.last_name_en || '',
                lastNameMr: row.last_name_mr || '',
                count: 0,
                partNos: new Set()
              };
            }
            lastNameGroups[key].count += Number(row.voter_count || 1);
            if (row.part_no) {
              lastNameGroups[key].partNos.add(row.part_no);
            }
          }
        });

        const sortedLastNames = Object.values(lastNameGroups)
          .map((ln: any) => ({
            ...ln,
            partNos: Array.from(ln.partNos)
          }))
          .sort((a: any, b: any) => b.count - a.count);

        setLastNames(sortedLastNames);
        setCachedData(cacheKey, { lastNames: sortedLastNames, acNumbers: uniqueAcNumbers });
      } catch (err) {
        console.error('Failed to fetch last names:', err);
      } finally {
        setLoading(false);
        setInitialLoad(false);
      }
    };

    fetchLastNames();
  }, []);

  const filteredLastNames = useMemo(() => {
    if (!lastNames) return [];

    return lastNames.filter(ln => {
      const term = searchTerm.toLowerCase();
      const searchTermMatch = ln.lastName.toLowerCase().includes(term) ||
        (ln.lastNameEn && ln.lastNameEn.toLowerCase().includes(term)) ||
        (ln.lastNameMr && ln.lastNameMr.toLowerCase().includes(term));

      if (!searchTermMatch) return false;

      if (selectedAcNo === 'all') return true;

      // Check if this last name has voters from the selected AC number
      return ln.partNos && ln.partNos.includes(selectedAcNo);
    });
  }, [lastNames, searchTerm, selectedAcNo]);



  const handleLastNameClick = async (lastNameData: any) => {
    try {
      setLoading(true);

      // Fetch ALL voters for this last name using pagination
      const allVoters = [];
      const pageSize = 1000;
      let page = 0;
      let hasMore = true;

      while (hasMore) {
        const { data, error } = await supabase
          .from('voters')
          .select('*')
          .or(`applicant_full_name.ilike.% ${lastNameData.lastName},applicant_full_name_l1.ilike.% ${lastNameData.lastName}`)
          .range(page * pageSize, (page + 1) * pageSize - 1);

        if (error) throw error;

        if (data && data.length > 0) {
          allVoters.push(...data);
          page++;

          if (data.length < pageSize) {
            hasMore = false;
          }
        } else {
          hasMore = false;
        }
      }

      // Filter by exact last name match (since OR query may be broad)
      const votersForLastName = allVoters.filter(voter => {
        const vFullName = (voter.applicant_full_name || voter.applicant_full_name_l1 || '').trim();
        const vLastName = vFullName.split(' ').pop() || '';
        return vLastName.toLowerCase() === lastNameData.lastName.toLowerCase();
      });

      console.log(`Found ${votersForLastName.length} voters for last name: ${lastNameData.lastName}`);
      onLastNameSelect(lastNameData.id, votersForLastName);
    } catch (err) {
      console.error('Failed to fetch voters for last name:', err);
      onLastNameSelect(lastNameData.id, []);
    } finally {
      setLoading(false);
    }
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
              placeholder={t('placeholder.searchLastName')}
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="pl-10 h-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60"
            />
          </div>
          <Select value={selectedAcNo} onValueChange={setSelectedAcNo}>
            <SelectTrigger className="w-full bg-white/10 border-white/20 text-primary-foreground">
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
