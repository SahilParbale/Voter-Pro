import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button, buttonVariants } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { ArrowLeft, Search, Users, Mic, CheckCircle, Clock } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { VoiceInput } from '@/components/VoiceInput';
import { buildFamilyGroups, identifyFamilyHead } from '@/utils/familyGroupingUtils';

interface FamilyVotingListViewProps {
  onBack: () => void;
  onFamilySelect: (houseNumber: string, voters: any[]) => void;
}

const FamilyVotingListView = ({ onBack, onFamilySelect }: FamilyVotingListViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [families, setFamilies] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [expandedFamily, setExpandedFamily] = useState<string | null>(null);
  const [selectedAcNo, setSelectedAcNo] = useState('all');
  const [acNumbers, setAcNumbers] = useState<string[]>([]);

  const getVoterName = (voter: any) => {
    return voter.applicant_full_name || voter.applicant_full_name_l1 || 'Unknown';
  };
  const getRelationName = (voter: any) => {
    return voter.relation_full_name || voter.relation_full_name_l1 || 'Unknown';
  };

  const getVotingStatus = (voter: any) => {
    if (voter.favor_status === 'voted') {
      return { status: 'completed', label: t('familyVoting.statusCompleted'), icon: CheckCircle, color: 'text-green-600' };
    } else {
      return { status: 'pending', label: t('familyVoting.statusPending'), icon: Clock, color: 'text-orange-600' };
    }
  };

  useEffect(() => {
    const fetchVoters = async () => {
      // Check cache first
      const cacheKey = 'family-voting-list-data';
      const ttl = 30 * 60 * 1000; // 30 minutes

      try {
        const cached = sessionStorage.getItem(cacheKey);
        if (cached) {
          const { data, timestamp } = JSON.parse(cached);
          if (Date.now() - timestamp < ttl) {
            console.log('Using cached family data');
            setFamilies(data.families);
            setAcNumbers(data.acNumbers);
            setLoading(false);
            return;
          }
        }
      } catch (e) {
        console.error('Cache read error:', e);
      }

      try {
        setLoading(true);

        const voters = [];
        const pageSize = 10000; // Increased from 1000 to reduce API calls
        let page = 0;
        let hasMore = true;

        console.log('Fetching all voters for family grouping...');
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

        voters.sort((a, b) => {
          const partNoCompare = (a.part_no || 0) - (b.part_no || 0);
          if (partNoCompare !== 0) return partNoCompare;
          return (a.slnoinpart || 0) - (b.slnoinpart || 0);
        });

        // Use new relation-based family grouping
        console.log('Building relation-based family groups...');
        const familyMap = buildFamilyGroups(voters);

        const uniqueAcNumbers = Array.from(new Set(voters.map(v => v.part_no).filter(Boolean))).sort((a: any, b: any) => a.localeCompare(b, undefined, { numeric: true }));
        setAcNumbers(uniqueAcNumbers);

        const processedFamilies = Array.from(familyMap.entries()).map(([key, members], index) => {
          if (members.length === 0) return null;

          // Sort members by serial number within the family
          members.sort((a, b) => (parseInt(a.slnoinpart || '0', 10) - parseInt(b.slnoinpart || '0', 10)));

          const head = identifyFamilyHead(members);
          const otherMembers = head
            ? members.filter(m => m.id !== head.id).sort((a, b) => (parseInt(a.slnoinpart || '0', 10) - parseInt(b.slnoinpart || '0', 10)))
            : members.slice(1);

          return {
            key,
            head: head || members[0],
            otherMembers,
            count: members.length,
            members
          };
        }).filter(Boolean);

        // Sort families by member count in descending order.
        processedFamilies.sort((a, b) => (b.count || 0) - (a.count || 0));

        setFamilies(processedFamilies as any[]);

        // Cache the result
        try {
          sessionStorage.setItem(cacheKey, JSON.stringify({
            data: { families: processedFamilies, acNumbers: uniqueAcNumbers },
            timestamp: Date.now()
          }));
          console.log('Cached family data for 30 minutes');
        } catch (e) {
          console.error('Cache write error:', e);
        }
      } catch (err) {
        console.error('Failed to fetch voters for family grouping:', err);
        toast({ title: 'Error', description: 'Could not load family data.', variant: 'destructive' });
      } finally {
        setLoading(false);
      }
    };

    fetchVoters();
  }, []);

  const filteredFamilies = useMemo(() =>
    families.filter(family => {
      const nameMatch = getVoterName(family.head).toLowerCase().includes(searchTerm.toLowerCase()) ||
        family.members.some((member: any) => getVoterName(member).toLowerCase().includes(searchTerm.toLowerCase()));

      const acNoMatch = selectedAcNo === 'all' || family.head.part_no === selectedAcNo;

      return nameMatch && acNoMatch;
    }), [families, searchTerm, selectedAcNo]
  );

  const toggleFamilyExpansion = (familyKey: string) => {
    setExpandedFamily(prev => (prev === familyKey ? null : familyKey));
  };

  const multiMemberFamilyCount = useMemo(() =>
    filteredFamilies
      .filter(family => family.count > 1)
      .reduce((sum, family) => sum + family.count, 0),
    [filteredFamilies]
  );

  const singleMemberFamilyCount = useMemo(() =>
    filteredFamilies.filter(family => family.count === 1).length,
    [filteredFamilies]
  );




  return (
    <div className="min-h-screen bg-background">
      <div className="bg-primary text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('familyVoting.title')}</h1>
        </div>
        <div className="space-y-3">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
            <VoiceInput
              placeholder={t('familyVoting.searchPlaceholder')}
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="pl-10 h-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60"
            />
          </div>
          <Select value={selectedAcNo} onValueChange={setSelectedAcNo}>
            <SelectTrigger className="bg-white/10 border-white/20 text-primary-foreground">
              <SelectValue placeholder={t('search.allACNumbers')} />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value="all">{t('search.allACNumbers')}</SelectItem>
              {acNumbers.map(acNo => (
                <SelectItem key={acNo} value={acNo}>AC {acNo}</SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
      </div>
      <div className="p-3 md:p-4 space-y-3">
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4 mb-4">
          <Card className="p-4 text-center card-elevated">
            <div className="text-2xl font-bold text-primary">{multiMemberFamilyCount}</div>
            <div className="text-sm text-muted-foreground">{t('familyVoting.votersInFamilies')}</div>
          </Card>
          <Card className="p-4 text-center card-elevated">
            <div className="text-2xl font-bold text-muted-foreground">{singleMemberFamilyCount}</div>
            <div className="text-sm text-muted-foreground">{t('familyVoting.singleMember')}</div>
          </Card>
        </div>

        {loading ? <p>{t('familyVoting.loadingFamilies')}</p> : filteredFamilies.map((family) => (
          <Card key={family.key} className="card-elevated border-border transition-shadow">
            <div className="p-4 cursor-pointer hover:bg-secondary/20" onClick={() => toggleFamilyExpansion(family.key)}>
              <div className="flex items-start justify-between gap-2">
                <div className="font-semibold break-words w-full pr-2">{getVoterName(family.head)} ({family.head.age})</div>
                <div className="text-right flex items-center gap-2 shrink-0">
                  <Users className="w-5 h-5 text-primary" />
                  <span className="font-bold text-lg">{family.count}</span>
                </div>
              </div>
            </div>
            {expandedFamily === family.key && (
              <div className="border-t p-4 space-y-3">
                {family.otherMembers.map((member: any) => {
                  const votingStatus = getVotingStatus(member);
                  const StatusIcon = votingStatus.icon;
                  return (
                    <div key={member.id} className="pl-4 border-l-2 border-primary">
                      <div className="flex items-center justify-between">
                        <div>
                          <p className="font-medium">{getVoterName(member)} ({member.age})</p>
                          <p className="text-sm text-muted-foreground">
                            {t('voter.relation')} {getRelationName(member)} {member.relation_type ? `(${member.relation_type})` : ''}
                          </p>
                        </div>
                        <div className="flex items-center gap-2">
                          <StatusIcon className={`w-4 h-4 ${votingStatus.color}`} />
                          <span className={`text-xs font-medium ${votingStatus.color}`}>
                            {votingStatus.label}
                          </span>
                        </div>
                      </div>
                    </div>
                  );
                })}
                <div className="pt-4 text-center">
                  <a
                    className={buttonVariants({ variant: "default" })}
                    onClick={(e) => {
                      e.stopPropagation(); // Prevent card click from toggling expansion
                      onFamilySelect(family.key, family.members);
                    }}
                  >
                    {t('familyVoting.viewAllMembers')}
                  </a>
                </div>
              </div>
            )}
          </Card>
        ))}
      </div>
    </div>
  );
};

export default FamilyVotingListView;