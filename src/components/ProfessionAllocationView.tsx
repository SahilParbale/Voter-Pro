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
  const professionOptions = [
    'Farmer', 'Teacher', 'Engineer', 'Doctor', 'Lawyer', 'Business Owner',
    'Government Employee', 'Private Employee', 'Student', 'Housewife',
    'Retired', 'Unemployed', 'Laborer', 'Driver', 'Shopkeeper', 'Clerk',
    'Nurse', 'Accountant', 'Salesperson', 'Other'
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
          .order('applicant_full_name', { ascending: true });

        if (error) throw error;
        setVoters(data || []);
      } catch (err) {
        console.error('Failed to fetch voters for profession allocation:', err);
        toast({ title: 'Error', description: 'Could not load voters.', variant: 'destructive' });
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
      toast({ title: 'No Profession Selected', description: 'Please select a profession to assign.', variant: 'destructive' });
      setLoading(false);
      return;
    }
    if (selectedVoterIds.length === 0) {
      toast({ title: 'No Voters Selected', description: 'Please select at least one voter.', variant: 'destructive' });
      setLoading(false);
      return;
    }

    try {
      const { error } = await supabase
        .from('voters')
        .update({ profession: selectedProfession })
        .in('id', selectedVoterIds);

      if (error) throw error;

      toast({ title: 'Success', description: 'Profession information updated successfully.' });
      setVoters(prev => prev.filter(v => !selectedVoterIds.includes(v.id)));
      setSelectedVoterIds([]);
      setSelectedProfession('');
    } catch (error: any) {
      console.error('Failed to save profession:', error);
      toast({ title: 'Error', description: error.message || 'Failed to update professions.', variant: 'destructive' });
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
          <CardHeader><CardTitle>Assign Profession</CardTitle></CardHeader>
          <CardContent className="space-y-4">
            <Select value={selectedProfession} onValueChange={setSelectedProfession}>
              <SelectTrigger><SelectValue placeholder="Select profession to assign" /></SelectTrigger>
              <SelectContent>
                {professionOptions.map(option => <SelectItem key={option} value={option}>{option}</SelectItem>)}
              </SelectContent>
            </Select>
            <Button onClick={handleSaveProfession} disabled={loading || selectedVoterIds.length === 0} className="w-full">
              {loading ? <Loader2 className="w-4 h-4 mr-2 animate-spin" /> : <Save className="w-4 h-4 mr-2" />}
              Save for Selected ({selectedVoterIds.length})
            </Button>
          </CardContent>
        </Card>

        <Card className="p-4 card-elevated">
          <CardHeader>
            <CardTitle>Voters with Missing Profession</CardTitle>
            <div className="relative pt-2">
              <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground z-10" />
              <VoiceInput placeholder="Search voter name..." value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10" />
            </div>
          </CardHeader>
          <CardContent className="max-h-96 overflow-y-auto space-y-2">
            {loading && voters.length === 0 ? <p>Loading...</p> :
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
