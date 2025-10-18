import { useState, useEffect } from 'react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { ArrowLeft, Search, Save, UserPlus } from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { supabase } from '@/integrations/supabase/client';

interface SurveyFormViewProps {
  onBack: () => void;
  voters: any[];
  onAddMember: () => void;
}

const SurveyFormView = ({ onBack, voters, onAddMember }: SurveyFormViewProps) => {
  const { t } = useLanguage();
  const [activeVoterId, setActiveVoterId] = useState<string | null>(null);
  const [formData, setFormData] = useState<any>({
    name: '',
    address: '',
    mobileNumber: '',
    society: '',
    serialNo: '',
    houseType: '',
    oldTown: '',
    caste: '',
    favourParty: '',
    role: '',
    bloodGroup: '',
    education: '',
    business: '',
    dateOfBirth: '',
    partyWorker: '',
    problems: '',
    dead: 'No',
    motherTongue: '',
    houseHoldIncome: '',
    votedPreviously: 'No',
    workerRating: 'Excellent'
  });
  const [newAddress, setNewAddress] = useState('');

  useEffect(() => {
    if (voters && voters.length > 0 && !activeVoterId) {
      setActiveVoterId(voters[0].id);
    }
  }, [voters, activeVoterId]);

  useEffect(() => {
    const voter = voters.find(v => v.id === activeVoterId);
    if (voter) {
      setFormData({
        name: voter.applicant_full_name || voter.applicant_full_name_l1 || '',
        address: voter.v_address || voter.v_address_l1 || '',
        mobileNumber: voter.mobile_number || '',
        society: voter.society || '',
        serialNo: voter.slnoinpart || '',
        houseType: '', // This info is not in the voter object
        oldTown: '', // This info is not in the voter object
        caste: voter.caste || '',
        favourParty: voter.favor_status || '',
        role: voter.role || '',
        bloodGroup: '', // This info is not in the voter object
        education: voter.education || '',
        business: voter.profession || '',
        dateOfBirth: voter.birthday || '',
        partyWorker: voter.party_worker || '',
        problems: '', // This is for new input
        dead: voter.is_dead ? 'Yes' : 'No',
        motherTongue: '', // This info is not in the voter object
        houseHoldIncome: '', // This info is not in the voter object
        votedPreviously: voter.has_voted ? 'Yes' : 'No',
        workerRating: 'Excellent'
      });
    }
  }, [activeVoterId, voters]);

  const handleInputChange = (field: string, value: string) => {
    setFormData(prev => ({ ...prev, [field]: value }));
  };

  const handleSave = async () => {
    const voter = voters.find(v => v.id === activeVoterId);
    if (!voter) return;

    const updates = {
      mobile_number: formData.mobileNumber,
      society: formData.society,
      caste: formData.caste,
      favor_status: formData.favourParty,
      role: formData.role,
      education: formData.education,
      profession: formData.business,
      birthday: formData.dateOfBirth,
      party_worker: formData.partyWorker,
      is_dead: formData.dead === 'Yes',
      v_address: newAddress || formData.address, // Prioritize new address if provided
    };

    const { error } = await supabase.from('voters').update(updates).eq('id', voter.id);

    if (error) {
      toast({ title: 'Error', description: 'Failed to save survey data.', variant: 'destructive' });
    } else {
      toast({ title: 'Success', description: 'Survey data saved successfully.' });
      onBack();
    }
  };

  return (
    <div className="min-h-screen bg-background">
      {/* Header */}
      <div className="bg-gradient-to-r from-primary to-primary-glow text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
            <Button
              variant="ghost"
              size="sm"
              onClick={onBack}
              className="text-primary-foreground hover:bg-white/10"
            >
              <ArrowLeft className="w-4 h-4" />
            </Button>
          <h1 className="text-lg font-semibold">Voter Survey</h1>
        </div>

        {/* Action Buttons */}
        <div className="flex gap-2">
          <Button onClick={handleSave} variant="ghost" size="sm" className="bg-primary text-primary-foreground hover:bg-primary/90 flex-1">
            <Save className="w-4 h-4 mr-2" />
            Save Survey
          </Button>
          <Button onClick={onAddMember} variant="ghost" size="sm" className="bg-primary text-primary-foreground hover:bg-primary/90 flex-1">
            <UserPlus className="w-4 h-4 mr-2" />
            Add Family Member
          </Button>
          <Button onClick={onBack} variant="ghost" size="sm" className="bg-primary text-primary-foreground hover:bg-primary/90 flex-1">
            <ArrowLeft className="w-4 h-4 mr-2" />
            Back
          </Button>
        </div>
      </div>

      {/* Survey Form */}
      <div className="p-4">
        {voters.length > 1 && (
          <Tabs value={activeVoterId || ''} onValueChange={setActiveVoterId} className="mb-4">
            <TabsList className="grid w-full grid-cols-3">
              {voters.map(v => (
                <TabsTrigger key={v.id} value={v.id}>{v.applicant_first_name || (v.applicant_full_name || '').split(' ')[0] || 'Voter'}</TabsTrigger>
              ))}
            </TabsList>
          </Tabs>
        )}

        <Card className="card-elevated border-border">
          <CardHeader>
            <CardTitle>Survey for: {formData.name || '...'}</CardTitle>
          </CardHeader>
          <CardContent>
            <div className="space-y-4">
              {/* Name */}

              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Name</label>
                <Input
                  placeholder="Name"
                  value={formData.name}
                  onChange={(e) => handleInputChange('name', e.target.value)}
                />
              </div>

              {/* Address */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Address</label>
                <Textarea
                  placeholder="Address"
                  value={formData.address}
                  onChange={(e) => handleInputChange('address', e.target.value)}
                  rows={3}
                />
              </div>

              {/* New Address */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">New Address</label>
                <Textarea
                  placeholder="Enter new address if changed"
                  value={newAddress}
                  onChange={(e) => setNewAddress(e.target.value)}
                  rows={3}
                />
              </div>

              {/* Mobile Number */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Mobile Number</label>
                <Input
                  placeholder="Mobile Number"
                  value={formData.mobileNumber}
                  onChange={(e) => handleInputChange('mobileNumber', e.target.value)}
                />
              </div>

              {/* Society */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Society</label>
                <Input
                  placeholder="Society"
                  value={formData.society}
                  onChange={(e) => handleInputChange('society', e.target.value)}
                />
              </div>

              {/* Serial No */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Serial No</label>
                <Input
                  placeholder="Serial No"
                  value={formData.serialNo}
                  onChange={(e) => handleInputChange('serialNo', e.target.value)}
                />
              </div>

              {/* House Type Checkboxes */}
              <div>
                <div className="flex gap-4 mb-4">
                  <label className="flex items-center gap-2">
                    <input type="checkbox" className="accent-primary" />
                    <span>Own</span>
                  </label>
                  <label className="flex items-center gap-2">
                    <input type="checkbox" className="accent-primary" />
                    <span>Rental</span>
                  </label>
                  <label className="flex items-center gap-2">
                    <input type="checkbox" className="accent-primary" />
                    <span>Close</span>
                  </label>
                  <label className="flex items-center gap-2">
                    <input type="checkbox" className="accent-primary" />
                    <span>Shifted</span>
                  </label>
                </div>
              </div>

              {/* Old Town */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Old town</label>
                <Input
                  placeholder="Old town"
                  value={formData.oldTown}
                  onChange={(e) => handleInputChange('oldTown', e.target.value)}
                />
              </div>

              {/* Caste */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Caste</label>
                <Input
                  placeholder="Caste"
                  value={formData.caste}
                  onChange={(e) => handleInputChange('caste', e.target.value)}
                />
              </div>

              {/* Favour Party */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Favour party</label>
                <Select value={formData.favourParty} onValueChange={(value) => handleInputChange('favourParty', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder="Favour party" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="party1">Party 1</SelectItem>
                    <SelectItem value="party2">Party 2</SelectItem>
                    <SelectItem value="party3">Party 3</SelectItem>
                  </SelectContent>
                </Select>
              </div>

              {/* Role */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Select Position</label>
                <Select value={formData.role} onValueChange={(value) => handleInputChange('role', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder="Role : Select options" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="polling_agent">Polling Agent</SelectItem>
                    <SelectItem value="booth_coordinator">Booth Coordinator</SelectItem>
                    <SelectItem value="party_worker">Party Worker</SelectItem>
                    <SelectItem value="page_president">Page President</SelectItem>
                    <SelectItem value="booth_president">Booth President</SelectItem>
                    <SelectItem value="social_media_team">Social Media Team</SelectItem>
                    <SelectItem value="well_wisher">Well Wisher</SelectItem>
                    <SelectItem value="political_leader">Political Leader</SelectItem>
                    <SelectItem value="community_member">Community Member</SelectItem>
                    <SelectItem value="local_business_person">Local Business Person</SelectItem>
                    <SelectItem value="society_community_member">Society Community Member</SelectItem>
                    <SelectItem value="other">Other</SelectItem>
                  </SelectContent>
                </Select>
              </div>

              {/* Blood Group */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Blood Group</label>
                <Select value={formData.bloodGroup} onValueChange={(value) => handleInputChange('bloodGroup', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder="Select blood group" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="A+">A+</SelectItem>
                    <SelectItem value="A-">A-</SelectItem>
                    <SelectItem value="B+">B+</SelectItem>
                    <SelectItem value="B-">B-</SelectItem>
                    <SelectItem value="AB+">AB+</SelectItem>
                    <SelectItem value="AB-">AB-</SelectItem>
                    <SelectItem value="O+">O+</SelectItem>
                    <SelectItem value="O-">O-</SelectItem>
                  </SelectContent>
                </Select>
              </div>

              {/* Education */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Education</label>
                <Select value={formData.education} onValueChange={(value) => handleInputChange('education', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder="Select education" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="primary">Primary</SelectItem>
                    <SelectItem value="secondary">Secondary</SelectItem>
                    <SelectItem value="graduate">Graduate</SelectItem>
                    <SelectItem value="postgraduate">Post Graduate</SelectItem>
                  </SelectContent>
                </Select>
              </div>

              {/* Business */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Business</label>
                <Select value={formData.business} onValueChange={(value) => handleInputChange('business', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder="Select business" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="agriculture">Agriculture</SelectItem>
                    <SelectItem value="business">Business</SelectItem>
                    <SelectItem value="service">Service</SelectItem>
                    <SelectItem value="other">Other</SelectItem>
                  </SelectContent>
                </Select>
              </div>

              {/* Date of Birth */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Date of Birth</label>
                <Input
                  type="date"
                  value={formData.dateOfBirth}
                  onChange={(e) => handleInputChange('dateOfBirth', e.target.value)}
                />
              </div>

              {/* Party Worker */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Party worker</label>
                <Input
                  placeholder="Party worker"
                  value={formData.partyWorker}
                  onChange={(e) => handleInputChange('partyWorker', e.target.value)}
                />
              </div>

              {/* Problems */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Problems</label>
                <Textarea
                  placeholder="Problems"
                  value={formData.problems}
                  onChange={(e) => handleInputChange('problems', e.target.value)}
                  rows={3}
                />
              </div>

              {/* Dead Status */}
              <div className="bg-white p-4 rounded-lg border">
                <div className="flex items-center gap-4">
                  <span className="font-medium">Dead</span>
                  <div className="flex gap-4">
                    <label className="flex items-center gap-2">
                      <input 
                        type="radio" 
                        name="dead" 
                        value="No" 
                        checked={formData.dead === 'No'}
                        onChange={(e) => handleInputChange('dead', e.target.value)}
                        className="accent-primary" 
                      />
                      No
                    </label>
                    <label className="flex items-center gap-2">
                      <input 
                        type="radio" 
                        name="dead" 
                        value="Yes" 
                        checked={formData.dead === 'Yes'}
                        onChange={(e) => handleInputChange('dead', e.target.value)}
                        className="accent-primary" 
                      />
                      Yes
                    </label>
                  </div>
                </div>
              </div>

              {/* Mother Tongue */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">Mother Tongue</label>
                <Input
                  placeholder="Mother Tongue"
                  value={formData.motherTongue}
                  onChange={(e) => handleInputChange('motherTongue', e.target.value)}
                />
              </div>

              {/* House Hold Income */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">House Hold Income</label>
                <Input
                  placeholder="House Hold Income"
                  value={formData.houseHoldIncome}
                  onChange={(e) => handleInputChange('houseHoldIncome', e.target.value)}
                />
              </div>

              {/* Voted Previously */}
              <div className="bg-white p-4 rounded-lg border">
                <div className="flex items-center gap-4">
                  <span className="font-medium">Voted Previously - Yes or No?</span>
                  <div className="flex gap-4">
                    <label className="flex items-center gap-2">
                      <input 
                        type="radio" 
                        name="votedPreviously" 
                        value="Yes" 
                        checked={formData.votedPreviously === 'Yes'}
                        onChange={(e) => handleInputChange('votedPreviously', e.target.value)}
                        className="accent-primary" 
                      />
                      Yes
                    </label>
                    <label className="flex items-center gap-2">
                      <input 
                        type="radio" 
                        name="votedPreviously" 
                        value="No" 
                        checked={formData.votedPreviously === 'No'}
                        onChange={(e) => handleInputChange('votedPreviously', e.target.value)}
                        className="accent-primary" 
                      />
                      No
                    </label>
                  </div>
                </div>
              </div>

              {/* Worker Rating */}
              <div className="bg-white p-4 rounded-lg border">
                <div className="space-y-3">
                  <div className="font-medium">How is worker as Online Neta Demo?</div>
                  <div className="space-y-2">
                    {['Excellent', 'Good', 'Average', 'Worst/Bad'].map((rating) => (
                      <label key={rating} className="flex items-center gap-2">
                        <input 
                          type="radio" 
                          name="workerRating" 
                          value={rating} 
                          checked={formData.workerRating === rating}
                          onChange={(e) => handleInputChange('workerRating', e.target.value)}
                          className="accent-primary" 
                        />
                        {rating}
                      </label>
                    ))}
                  </div>
                </div>
              </div>

              {/* Save Button */}
              <Button onClick={handleSave} className="w-full bg-primary hover:bg-primary/90">
                <Save className="w-4 h-4 mr-2" />
                Save Survey
              </Button>
            </div>
          </CardContent>
        </Card>
      </div>
    </div>
  );
};

export default SurveyFormView;