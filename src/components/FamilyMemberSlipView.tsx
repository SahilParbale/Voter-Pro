import { useState, useEffect, useMemo } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button, buttonVariants } from '@/components/ui/button';
import { Checkbox } from '@/components/ui/checkbox';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { ArrowLeft, Search, Users, Mic } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { VoiceInput } from '@/components/VoiceInput';

interface FamilyMemberSlipViewProps {
  onBack: () => void;
}

const FamilyMemberSlipView = ({ onBack }: FamilyMemberSlipViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [families, setFamilies] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [expandedFamily, setExpandedFamily] = useState<string | null>(null);
  const [selectedAcNo, setSelectedAcNo] = useState('all');
  const [acNumbers, setAcNumbers] = useState<string[]>([]);
  const [selectedMembers, setSelectedMembers] = useState<any[]>([]);

  const getVoterName = (voter: any) => {
    return voter.applicant_full_name || voter.applicant_full_name_l1 || 'Unknown';
  };
  const getRelationName = (voter: any) => {
    return voter.relation_full_name || voter.relation_full_name_l1 || 'Unknown';
  };
  useEffect(() => {
    const fetchVoters = async () => {
      // Check cache first
      const cacheKey = 'family-member-slip-data';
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

        const finalFamilyGroups: any[] = [];
        if (voters.length > 0) {
          let currentFamily = [voters[0]];

          for (let i = 1; i < voters.length; i++) {
            const prevVoter = voters[i - 1];
            const currentVoter = voters[i];

            const serialDiff = Math.abs((currentVoter.slnoinpart || 0) - (prevVoter.slnoinpart || 0));
            const samePart = prevVoter.part_no === currentVoter.part_no;
            const sameLastName = (prevVoter.applicant_last_name || prevVoter.applicant_last_name_l1) === (currentVoter.applicant_last_name || currentVoter.applicant_last_name_l1);

            const getNormalizedHouseNo = (voter: any) => {
              let houseNo = voter.house_number || '';
              const devanagariDigits: { [key: string]: string } = {
                '०': '0', '१': '1', '२': '2', '३': '3', '४': '4',
                '५': '5', '६': '6', '७': '7', '८': '8', '९': '9'
              };
              const standardDigits = houseNo.split('').map(char => devanagariDigits[char] || char).join('');
              return parseInt(standardDigits.replace(/\D/g, ''), 10);
            };
            const prevHouseNo = getNormalizedHouseNo(prevVoter);
            const currentHouseNo = getNormalizedHouseNo(currentVoter);
            const sameHouseNo = !isNaN(prevHouseNo) && !isNaN(currentHouseNo) && prevHouseNo === currentHouseNo;

            if (samePart && sameLastName && sameHouseNo && serialDiff <= 5) {
              currentFamily.push(currentVoter);
            } else {
              finalFamilyGroups.push(currentFamily);
              currentFamily = [currentVoter];
            }
          }
          finalFamilyGroups.push(currentFamily);
        }

        const uniqueAcNumbers = Array.from(new Set(voters.map(v => v.part_no).filter(Boolean))).sort();
        setAcNumbers(uniqueAcNumbers);

        const processedFamilies = finalFamilyGroups.map((members, index) => {
          if (members.length === 0) return null;

          let head = null;
          let otherMembers = [...members];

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



  const handlePrintSlip = () => {
    if (selectedMembers.length === 0) return;

    const printContent = selectedMembers.map(voter => {
      const voterName = getVoterName(voter);
      return `
        <div style="font-family: Arial, sans-serif; padding: 15px; border: 1px solid #ccc; margin-bottom: 15px; page-break-inside: avoid;">
          <h3 style="text-align: center; margin: 0; font-size: 16px;">विधानसभा मतदारसंघ निवडणूक - 2025</h3>
          <hr>
          <p style="margin: 4px 0; font-size: 14px;"><b>बूथ नं :</b> ${voter?.ac_no || ''}-${voter?.part_no || ''}</p>
          <p style="margin: 4px 0; font-size: 14px;"><b>अनु क्र. :</b> ${voter?.slnoinpart || ''}</p>
          <p style="margin: 4px 0; font-size: 14px;"><b>नाव :</b> ${voterName}</p>
          <p style="margin: 4px 0; font-size: 14px;"><b>वय :</b> ${voter?.age || ''}</p>
          <p style="margin: 4px 0; font-size: 14px;"><b>कार्ड नं :</b> ${voter?.epic_number || ''}</p>
          <p style="margin: 4px 0; font-size: 14px;"><b>मतदान केंद्र :</b> ${voter?.booth_address || voter?.booth_address_l1 || ''}</p>
        </div>
      `;
    }).join('');

    const printWindow = window.open('', '_blank');
    if (printWindow) {
      printWindow.document.write(`
        <html>
          <head>
            <title>Family Member Slip</title>
            <style>
              @media print {
                @page { margin: 0; }
                body { margin: 1.6cm; }
              }
            </style>
          </head>
          <body>${printContent}</body>
        </html>
      `);
      printWindow.document.close();
      printWindow.focus();
      setTimeout(() => {
        printWindow.print();
        printWindow.close();
      }, 500);
    } else {
      toast({ title: 'Error', description: 'Could not open print window. Please disable pop-up blockers.', variant: 'destructive' });
    }
  };

  const handleShareOnWhatsApp = () => {
    if (selectedMembers.length === 0) return;

    const message = selectedMembers.map(voter => {
      const voterName = getVoterName(voter);
      return `विधानसभा मतदारसंघ निवडणूक - 2025
------------------------------------
*बूथ नं* : ${voter?.ac_no || ''}-${voter?.part_no || ''}
*अनु क्र.* : ${voter?.slnoinpart || ''}
*नाव* : ${voterName}
*वय* : ${voter?.age || ''}
*कार्ड नं* : ${voter?.epic_number || ''}
*मतदान केंद्र* : ${voter?.booth_address || voter?.booth_address_l1 || ''}`;
    }).join('\n\n');

    const whatsappUrl = `https://wa.me/?text=${encodeURIComponent(message)}`;
    window.open(whatsappUrl, '_blank');

    toast({
      title: 'Opening WhatsApp',
      description: 'Family member details are ready to be shared.'
    });
  };


  return (
    <div className="min-h-screen bg-background flex flex-col">
      {/* Header - Sticky */}
      <div className="bg-primary text-primary-foreground p-4 sticky top-0 z-50 shadow-lg">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.familymemberslip')}</h1>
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
            <div className="p-4">
              <div className="flex items-center justify-between">
                <div className="flex items-center">
                  <Checkbox
                    id={`family-select-${family.key}`}
                    className="mr-2"
                    checked={family.members.every((m: any) => selectedMembers.some(sm => sm.id === m.id))}
                    onCheckedChange={(checked) => {
                      if (checked) {
                        setSelectedMembers(prev => [...prev, ...family.members.filter((m: any) => !prev.some(pm => pm.id === m.id))]);
                      } else {
                        setSelectedMembers(prev => prev.filter(m => !family.members.some((fm: any) => fm.id === m.id)));
                      }
                    }}
                  />
                  <label htmlFor={`family-select-${family.key}`} className="font-semibold cursor-pointer" onClick={() => toggleFamilyExpansion(family.key)}>{getVoterName(family.head)} ({family.head.age})</label>
                </div>
                <div className="text-right flex items-center gap-2 cursor-pointer" onClick={() => toggleFamilyExpansion(family.key)}>
                  <Users className="w-5 h-5 text-primary" />
                  <span className="font-bold text-lg">{family.count}</span>
                </div>
              </div>
            </div>
            {expandedFamily === family.key && (
              <div className="border-t p-4 space-y-3">
                {family.otherMembers.map((member: any) => (
                  <div key={member.id} className="flex items-center pl-4 border-l-2 border-primary">
                    <Checkbox
                      id={`member-${member.id}`}
                      className="mr-2"
                      checked={selectedMembers.some(m => m.id === member.id)}
                      onCheckedChange={(checked) => {
                        if (checked) {
                          setSelectedMembers(prev => [...prev, member]);
                        } else {
                          setSelectedMembers(prev => prev.filter(m => m.id !== member.id));
                        }
                      }}
                    />
                    <label htmlFor={`member-${member.id}`}>
                      <p className="font-medium">{getVoterName(member)} ({member.age})</p>
                      <p className="text-sm text-muted-foreground">
                        Relation: {member.relation_type || 'Unknown'} of {getRelationName(member)}
                      </p>
                    </label>
                  </div>
                ))}
              </div>
            )}
          </Card>
        ))}
      </div>
      {/* Footer - Sticky */}
      <div className="bg-background p-4 sticky bottom-0 z-50 border-t">
        <div className="flex gap-4">
          <Button
            className="flex-1"
            onClick={handlePrintSlip}
            disabled={selectedMembers.length === 0}
          >
            Print Slip
          </Button>
          <Button
            className="flex-1"
            onClick={handleShareOnWhatsApp}
            disabled={selectedMembers.length === 0}
          >
            Share on WhatsApp
          </Button>
        </div>
      </div>
    </div>
  );
};

export default FamilyMemberSlipView;