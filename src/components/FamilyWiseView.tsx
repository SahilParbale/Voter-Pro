import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button, buttonVariants } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { ArrowLeft, Search, Users, Mic } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { VoiceInput } from '@/components/VoiceInput';

interface FamilyWiseViewProps {
  onBack: () => void;
  onFamilySelect: (houseNumber: string, voters: any[]) => void;
}

const FamilyWiseView = ({ onBack, onFamilySelect }: FamilyWiseViewProps) => {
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
  useEffect(() => {
    const fetchVoters = async () => {
      // Check cache first
      const cacheKey = 'family-wise-data';
      const ttl = 30 * 60 * 1000; // 30 minutes

      try {
        const cached = sessionStorage.getItem(cacheKey);
        if (cached) {
          const { data, timestamp } = JSON.parse(cached);
          if (Date.now() - timestamp < ttl) {
            console.log('Using cached family-wise data');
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

        // Helper to normalize house numbers
        const getNormalizedHouseNo = (voter: any) => {
          let houseNo = voter.house_number || '';
          const devanagariDigits: { [key: string]: string } = {
            '०': '0', '१': '1', '२': '2', '३': '3', '४': '4',
            '५': '5', '६': '6', '७': '7', '८': '8', '९': '9'
          };
          const standardDigits = houseNo.split('').map(char => devanagariDigits[char] || char).join('');
          return standardDigits.replace(/\D/g, ''); // Keep as string for key
        };

        // Group by unique key: part_no + house_number + last_name
        const familyMap = new Map<string, any[]>();

        voters.forEach(voter => {
          const partNo = voter.part_no || '0';
          const houseNo = getNormalizedHouseNo(voter);
          const lastName = (voter.applicant_last_name || voter.applicant_last_name_l1 || '').trim().toLowerCase();

          // Create a composite key
          const key = `${partNo}-${houseNo}-${lastName}`;

          if (!familyMap.has(key)) {
            familyMap.set(key, []);
          }
          familyMap.get(key)?.push(voter);
        });

        const uniqueAcNumbers = Array.from(new Set(voters.map(v => v.part_no).filter(Boolean))).sort();
        setAcNumbers(uniqueAcNumbers);

        const processedFamilies = Array.from(familyMap.values()).map((members, index) => {
          if (members.length === 0) return null;

          // Sort members by serial number within the family
          members.sort((a, b) => (a.slnoinpart || 0) - (b.slnoinpart || 0));

          let head = null;
          let otherMembers = [...members];

          // Try to find a central male figure (father/husband) to act as the head of the family.
          const potentialHeads = members.filter(m =>
            members.some(other =>
              (other.relation_type === 'F' || other.relation_type === 'H') &&
              (getRelationName(other) || '').toLowerCase().includes(((m.applicant_full_name || '').split(' ')[0] || '').toLowerCase())
            )
          );

          if (potentialHeads.length > 0) {
            head = potentialHeads.reduce((eldest, current) =>
              (current.age || 0) > (eldest.age || 0) ? current : eldest
            );
          } else {
            head = members.reduce((eldest, current) =>
              (current.age || 0) > (eldest.age || 0) ? current : eldest, members[0]
            );
          }

          if (head) {
            otherMembers = members
              .filter(m => m.id !== head.id)
              .sort((a, b) => (a.slnoinpart || 0) - (b.slnoinpart || 0));
          } else {
            head = members[0] || null;
            otherMembers = members.slice(1);
          }

          return { key: `family-${index}`, head, otherMembers, count: members.length, members };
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
          console.log('Cached family-wise data for 30 minutes');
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
    <div className="min-h-screen bg-background flex flex-col">
      {/* Header - Sticky */}
      <div className="bg-primary text-primary-foreground p-4 sticky top-0 z-50 shadow-lg">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.family')}</h1>
        </div>
        <div className="space-y-3">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400 z-10" />
            <VoiceInput
              placeholder={t('placeholder.searchMemberName')}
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
      {/* Results - Scrollable */}
      <div className="p-4 space-y-3 flex-1 overflow-y-auto">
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

        {loading ? <p>{t('search.loadingFamilies')}</p> : filteredFamilies.map((family) => (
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
                {family.otherMembers.map((member: any) => (
                  <div key={member.id} className="pl-4 border-l-2 border-primary">
                    <p className="font-medium">{getVoterName(member)} ({member.age})</p>
                    <p className="text-sm text-muted-foreground">
                      Relation: {member.relation_type || 'Unknown'} of {getRelationName(member)}
                    </p>
                  </div>
                ))}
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

export default FamilyWiseView;