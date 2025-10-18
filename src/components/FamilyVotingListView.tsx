import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button, buttonVariants } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { ArrowLeft, Search, Users, Mic, CheckCircle, Clock } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { useVoiceRecognition } from '@/hooks/useVoiceRecognition';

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
    return voter.applicant_full_name || voter.applicant_full_name_l1 || [voter.applicant_first_name, voter.applicant_last_name].filter(Boolean).join(' ') || 'Unknown';
  };
  const getRelationName = (voter: any) => {
    return voter.relation_full_name || voter.relation_full_name_l1 || 'Unknown';
  };

  const getVotingStatus = (voter: any) => {
    if (voter.favor_status === 'voted') {
      return { status: 'completed', label: 'Completed', icon: CheckCircle, color: 'text-green-600' };
    } else if (voter.favor_status && voter.favor_status !== 'voted') {
      return { status: 'pending', label: 'Pending', icon: Clock, color: 'text-orange-600' };
    } else {
      return { status: 'unknown', label: 'Unknown', icon: Clock, color: 'text-gray-600' };
    }
  };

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

        voters.sort((a, b) => {
          const partNoCompare = (a.part_no || 0) - (b.part_no || 0);
          if (partNoCompare !== 0) return partNoCompare;
          return (a.slnoinpart || 0) - (b.slnoinpart || 0);
        });

        const finalFamilyGroups: any[] = [];
        if (voters.length > 0) {
          let currentFamily = [voters[0]];

          for (let i = 1; i < voters.length; i++) {
            const prevVoter = voters[i - 1];
            const currentVoter = voters[i];

            const serialDiff = Math.abs((currentVoter.slnoinpart || 0) - (prevVoter.slnoinpart || 0));
            const samePart = prevVoter.part_no === currentVoter.part_no;
            const sameLastName = (prevVoter.applicant_last_name || prevVoter.applicant_last_name_l1) === (currentVoter.applicant_last_name || currentVoter.applicant_last_name_l1);
            
            // Normalize house numbers by extracting only digits to handle inconsistencies.
            const getNormalizedHouseNo = (voter: any) => {
              let houseNo = voter.house_number || '';
              const devanagariDigits: { [key: string]: string } = {
                '०': '0', '१': '1', '२': '2', '३': '3', '४': '4',
                '५': '5', '६': '6', '७': '7', '८': '8', '९': '9'
              };
              // Replace Devanagari digits with Latin digits, then strip non-numeric characters.
              const standardDigits = houseNo.split('').map(char => devanagariDigits[char] || char).join('');
              return parseInt(standardDigits.replace(/\D/g, ''), 10);
            };
            const prevHouseNo = getNormalizedHouseNo(prevVoter);
            const currentHouseNo = getNormalizedHouseNo(currentVoter);
            const sameHouseNo = !isNaN(prevHouseNo) && !isNaN(currentHouseNo) && prevHouseNo === currentHouseNo;

            // Group together if serial number is close, in the same part, share a last name, and have the same house number.
            if (samePart && sameLastName && sameHouseNo && serialDiff <= 5) {
              currentFamily.push(currentVoter);
            } else {
              finalFamilyGroups.push(currentFamily);
              currentFamily = [currentVoter];
            }
          }
          finalFamilyGroups.push(currentFamily); // Add the last family
        }

        const uniqueAcNumbers = Array.from(new Set(voters.map(v => v.part_no).filter(Boolean))).sort();
        setAcNumbers(uniqueAcNumbers);

        const processedFamilies = finalFamilyGroups.map((members, index) => {
          if (members.length === 0) return null;

          let head = null;
          let otherMembers = [...members];

          // Try to find a central male figure (father/husband) to act as the head of the family.
          // This is a common pattern in Indian voter lists.
          const potentialHeads = members.filter(m =>
            members.some(other =>
              (other.relation_type === 'F' || other.relation_type === 'H') &&
              (getRelationName(other) || '').toLowerCase().includes((m.applicant_first_name || '').toLowerCase())
            )
          );

          if (potentialHeads.length > 0) {
            // If we found potential heads, pick the eldest among them.
            head = potentialHeads.reduce((eldest, current) =>
              (current.age || 0) > (eldest.age || 0) ? current : eldest
            );
          } else {
            // Fallback to the eldest person if no clear central figure is found.
            head = members.reduce((eldest, current) =>
              (current.age || 0) > (eldest.age || 0) ? current : eldest, members[0]
            );
          }

          if (head) {
            otherMembers = members
              .filter(m => m.id !== head.id)
              .sort((a, b) => (a.slnoinpart || 0) - (b.slnoinpart || 0));
          } else {
            // If for some reason head is null (e.g., empty members array), handle gracefully.
            head = members[0] || null;
            otherMembers = members.slice(1);
          }

          return { key: `family-${index}`, head, otherMembers, count: members.length, members };
        }).filter(Boolean);

        // Sort families by member count in descending order.
        processedFamilies.sort((a, b) => (b.count || 0) - (a.count || 0));

        setFamilies(processedFamilies as any[]);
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

  const { isListening, startListening, isSupported } = useVoiceRecognition({
    onResult: (transcript) => setSearchTerm(transcript),
    lang: t('language.code') || 'en-US',
  });


  return (
    <div className="min-h-screen bg-background">
      <div className="bg-gradient-to-r from-primary to-primary-glow text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">Family Member Voting List</h1>
        </div>
        <div className="space-y-3">
          <div className="relative">
            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-primary-foreground/60" />
            <Input placeholder="Search by member name..." value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10 pr-10 bg-white/10 border-white/20 text-primary-foreground placeholder:text-primary-foreground/60" />
            {isSupported && (
              <Button size="sm" variant="ghost" className={`absolute right-1 top-1/2 transform -translate-y-1/2 text-primary-foreground ${isListening ? 'animate-pulse text-red-400' : ''}`} onClick={startListening}>
                <Mic className="w-4 h-4" />
              </Button>
            )}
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
      <div className="p-4 space-y-3">
        <div className="grid grid-cols-2 gap-4 mb-4">
          <Card className="p-4 text-center card-elevated">
            <div className="text-2xl font-bold text-primary">{multiMemberFamilyCount}</div>
            <div className="text-sm text-muted-foreground">Voters in Families (&gt;1 Member)</div>
          </Card>
          <Card className="p-4 text-center card-elevated">
            <div className="text-2xl font-bold text-muted-foreground">{singleMemberFamilyCount}</div>
            <div className="text-sm text-muted-foreground">Single Member</div>
          </Card>
        </div>

        {loading ? <p>Loading families...</p> : filteredFamilies.map((family) => (
          <Card key={family.key} className="card-elevated border-border transition-shadow">
            <div className="p-4 cursor-pointer hover:bg-secondary/20" onClick={() => toggleFamilyExpansion(family.key)}>
              <div className="flex items-center justify-between">
                <div className="font-semibold">{getVoterName(family.head)} ({family.head.age})</div>
                <div className="text-right flex items-center gap-2">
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
                            Relation: {member.relation_type || 'Unknown'} of {getRelationName(member)}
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
                    View All Members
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