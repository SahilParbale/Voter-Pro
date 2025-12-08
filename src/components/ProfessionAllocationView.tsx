import { useState, useEffect, useMemo } from 'react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { VoiceInput } from '@/components/VoiceInput';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search, Briefcase, Save, Loader2 } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { Checkbox } from '@/components/ui/checkbox';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';

interface ProfessionAllocationViewProps {
  onBack: () => void;
}

const ProfessionAllocationView = ({ onBack }: ProfessionAllocationViewProps) => {
  const { t } = useLanguage();

  // Create profession options with translation keys
  const professionOptions = [
    { value: 'Farmer', label: t('profession.option.farmer') },
    { value: 'Teacher', label: t('profession.option.teacher') },
    { value: 'Engineer', label: t('profession.option.engineer') },
    { value: 'Doctor', label: t('profession.option.doctor') },
    { value: 'Lawyer', label: t('profession.option.lawyer') },
    { value: 'Business Owner', label: t('profession.option.businessOwner') },
    { value: 'Government Employee', label: t('profession.option.governmentEmployee') },
    { value: 'Private Employee', label: t('profession.option.privateEmployee') },
    { value: 'Student', label: t('profession.option.student') },
    { value: 'Housewife', label: t('profession.option.housewife') },
    { value: 'Retired', label: t('profession.option.retired') },
    { value: 'Unemployed', label: t('profession.option.unemployed') },
    { value: 'Laborer', label: t('profession.option.laborer') },
    { value: 'Driver', label: t('profession.option.driver') },
    { value: 'Shopkeeper', label: t('profession.option.shopkeeper') },
    { value: 'Clerk', label: t('profession.option.clerk') },
    { value: 'Nurse', label: t('profession.option.nurse') },
    { value: 'Accountant', label: t('profession.option.accountant') },
    { value: 'Salesperson', label: t('profession.option.salesperson') },
    { value: 'Other', label: t('profession.option.other') }
  ];

  const [searchTerm, setSearchTerm] = useState('');
  const [loading, setLoading] = useState(false);
  const [voters, setVoters] = useState<any[]>([]);
  const [selectedVoterIds, setSelectedVoterIds] = useState<string[]>([]);
  const [selectedProfession, setSelectedProfession] = useState<string>('');

  useEffect(() => {
    const fetchVoters = async () => {
      try {
        setLoading(true);
        const { data, error } = await supabase
          .from('voters')
          .select('*')
          .or('profession.is.null,profession.eq.')
          .order('slnoinpart', { ascending: true });

        if (error) throw error;
        setVoters(data || []);
      } catch (err) {
        console.error('Failed to fetch voters for profession allocation:', err);
        toast({ title: t('profession.error'), description: t('profession.errorLoadVoters'), variant: 'destructive' });
      } finally {
        setLoading(false);
      }
    };
    fetchVoters();
  }, []);

  const filteredVoters = useMemo(() =>
    voters.filter(v =>
      (v.applicant_full_name || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
      (v.applicant_full_name_l1 || '').toLowerCase().includes(searchTerm.toLowerCase())
    ), [voters, searchTerm]
  );

  const handleVoterSelect = (voterId: string, isSelected: boolean) => {
    setSelectedVoterIds(prev =>
      isSelected ? [...prev, voterId] : prev.filter(id => id !== voterId)
    );
  };

  const handleSaveProfession = async () => {
    setLoading(true);
    if (!selectedProfession) {
      toast({ title: t('profession.noProfessionSelected'), description: t('profession.pleaseSelectProfession'), variant: 'destructive' });
      setLoading(false);
      return;
    }
    if (selectedVoterIds.length === 0) {
      toast({ title: t('profession.noVotersSelected'), description: t('profession.pleaseSelectVoter'), variant: 'destructive' });
      setLoading(false);
      return;
    }

    try {
      const { error } = await supabase
        .from('voters')
        .update({ profession: selectedProfession })
        .in('id', selectedVoterIds);

      if (error) throw error;

      toast({ title: t('profession.success'), description: t('profession.successDesc') });
      setVoters(prev => prev.filter(v => !selectedVoterIds.includes(v.id)));
      setSelectedVoterIds([]);
      setSelectedProfession('');
    } catch (error: any) {
      console.error('Failed to save profession:', error);
      toast({ title: t('profession.error'), description: error.message || t('profession.errorUpdate'), variant: 'destructive' });
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-background">
      <div className="bg-primary text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-white hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <div className="flex items-center gap-2">
            <Briefcase className="w-5 h-5" />
            <h1 className="text-lg font-semibold">{t('reports.professionallocation')}</h1>
          </div>
        </div>
      </div>

      <div className="p-4 space-y-6">
        <Card className="p-4 card-elevated">
          <CardHeader><CardTitle>{t('profession.assignProfession')}</CardTitle></CardHeader>
          <CardContent className="space-y-4">
            <Select value={selectedProfession} onValueChange={setSelectedProfession}>
              <SelectTrigger><SelectValue placeholder={t('profession.selectProfessionToAssign')} /></SelectTrigger>
              <SelectContent>
                {professionOptions.map(option => <SelectItem key={option.value} value={option.value}>{option.label}</SelectItem>)}
              </SelectContent>
            </Select>
            <Button onClick={handleSaveProfession} disabled={loading || selectedVoterIds.length === 0} className="w-full">
              {loading ? <Loader2 className="w-4 h-4 mr-2 animate-spin" /> : <Save className="w-4 h-4 mr-2" />}
              {t('profession.saveForSelected')} ({selectedVoterIds.length})
            </Button>
          </CardContent>
        </Card>

        <Card className="p-4 card-elevated">
          <CardHeader>
            <CardTitle>{t('profession.votersWithMissingProfession')}</CardTitle>
            <div className="relative pt-2">
              <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground z-10" />
              <VoiceInput placeholder={t('profession.searchVoterName')} value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10" />
            </div>
          </CardHeader>
          <CardContent className="max-h-96 overflow-y-auto space-y-2">
            {loading && voters.length === 0 ? <p>{t('profession.loading')}</p> :
              filteredVoters.map((voter) => (
                <div key={voter.id} className="flex items-center space-x-2 p-2 rounded-md hover:bg-secondary">
                  <Checkbox
                    id={`voter-${voter.id}`}
                    checked={selectedVoterIds.includes(voter.id)}
                    onCheckedChange={(checked) => handleVoterSelect(voter.id, !!checked)}
                  />
                  <Label htmlFor={`voter-${voter.id}`} className="flex-1 cursor-pointer">
                    {voter.applicant_full_name || voter.applicant_full_name_l1}
                    <span className="text-muted-foreground text-xs block">{voter.v_address || voter.v_address_l1}</span>
                  </Label>
                </div>
              ))
            }
          </CardContent>
        </Card>
      </div>
    </div>
  );
};

export default ProfessionAllocationView;
