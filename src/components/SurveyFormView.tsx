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
      toast({ title: t('common.error'), description: t('voterSurvey.errorSaving'), variant: 'destructive' });
    } else {
      toast({ title: t('common.success'), description: t('voterSurvey.successSaving') });
      onBack();
    }
  };

  return (
    <div className="min-h-screen bg-background">
      {/* Header */}
      <div className="bg-primary text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button
            variant="ghost"
            size="sm"
            onClick={onBack}
            className="text-primary-foreground hover:bg-white/10"
          >
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('voterSurvey.title')}</h1>
        </div>

        {/* Action Buttons */}
        <div className="flex gap-2">
          <Button onClick={handleSave} variant="ghost" size="sm" className="bg-primary text-primary-foreground hover:bg-primary/90 flex-1">
            <Save className="w-4 h-4 mr-2" />
            {t('voterSurvey.saveSurvey')}
          </Button>
          <Button onClick={onAddMember} variant="ghost" size="sm" className="bg-primary text-primary-foreground hover:bg-primary/90 flex-1">
            <UserPlus className="w-4 h-4 mr-2" />
            {t('voterSurvey.addFamilyMember')}
          </Button>
          <Button onClick={onBack} variant="ghost" size="sm" className="bg-primary text-primary-foreground hover:bg-primary/90 flex-1">
            <ArrowLeft className="w-4 h-4 mr-2" />
            {t('voterSurvey.back')}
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
            <CardTitle>{t('voterSurvey.surveyFor')}: {formData.name || '...'}</CardTitle>
          </CardHeader>
          <CardContent>
            <div className="space-y-4">
              {/* Name */}

              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.name')}</label>
                <Input
                  placeholder={t('voterSurvey.name')}
                  value={formData.name}
                  onChange={(e) => handleInputChange('name', e.target.value)}
                />
              </div>

              {/* Address */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.address')}</label>
                <Textarea
                  placeholder={t('voterSurvey.address')}
                  value={formData.address}
                  onChange={(e) => handleInputChange('address', e.target.value)}
                  rows={3}
                />
              </div>

              {/* New Address */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.newAddress')}</label>
                <Textarea
                  placeholder={t('voterSurvey.newAddressPlaceholder')}
                  value={newAddress}
                  onChange={(e) => setNewAddress(e.target.value)}
                  rows={3}
                />
              </div>

              {/* Mobile Number */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.mobileNumber')}</label>
                <Input
                  placeholder={t('voterSurvey.mobileNumber')}
                  value={formData.mobileNumber}
                  onChange={(e) => handleInputChange('mobileNumber', e.target.value)}
                />
              </div>

              {/* Society */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.society')}</label>
                <Input
                  placeholder={t('voterSurvey.society')}
                  value={formData.society}
                  onChange={(e) => handleInputChange('society', e.target.value)}
                />
              </div>

              {/* Serial No */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.serialNo')}</label>
                <Input
                  placeholder={t('voterSurvey.serialNo')}
                  value={formData.serialNo}
                  onChange={(e) => handleInputChange('serialNo', e.target.value)}
                />
              </div>

              {/* House Type Checkboxes */}
              <div>
                <div className="flex gap-4 mb-4">
                  <label className="flex items-center gap-2">
                    <input type="checkbox" className="accent-primary" />
                    <span>{t('voterSurvey.own')}</span>
                  </label>
                  <label className="flex items-center gap-2">
                    <input type="checkbox" className="accent-primary" />
                    <span>{t('voterSurvey.rental')}</span>
                  </label>
                  <label className="flex items-center gap-2">
                    <input type="checkbox" className="accent-primary" />
                    <span>{t('voterSurvey.close')}</span>
                  </label>
                  <label className="flex items-center gap-2">
                    <input type="checkbox" className="accent-primary" />
                    <span>{t('voterSurvey.shifted')}</span>
                  </label>
                </div>
              </div>

              {/* Old Town */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.oldTown')}</label>
                <Input
                  placeholder={t('voterSurvey.oldTown')}
                  value={formData.oldTown}
                  onChange={(e) => handleInputChange('oldTown', e.target.value)}
                />
              </div>

              {/* Caste */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.caste')}</label>
                <Input
                  placeholder={t('voterSurvey.caste')}
                  value={formData.caste}
                  onChange={(e) => handleInputChange('caste', e.target.value)}
                />
              </div>

              {/* Favour Party */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.favourParty')}</label>
                <Select value={formData.favourParty} onValueChange={(value) => handleInputChange('favourParty', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder={t('voterSurvey.favourParty')} />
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
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.selectPosition')}</label>
                <Select value={formData.role} onValueChange={(value) => handleInputChange('role', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder={t('voterSurvey.roleSelect')} />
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
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.bloodGroup')}</label>
                <Select value={formData.bloodGroup} onValueChange={(value) => handleInputChange('bloodGroup', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder={t('voterSurvey.selectBloodGroup')} />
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
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.education')}</label>
                <Select value={formData.education} onValueChange={(value) => handleInputChange('education', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder={t('voterSurvey.selectEducation')} />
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
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.business')}</label>
                <Select value={formData.business} onValueChange={(value) => handleInputChange('business', value)}>
                  <SelectTrigger>
                    <SelectValue placeholder={t('voterSurvey.selectBusiness')} />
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
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.dateOfBirth')}</label>
                <Input
                  type="date"
                  value={formData.dateOfBirth}
                  onChange={(e) => handleInputChange('dateOfBirth', e.target.value)}
                />
              </div>

              {/* Party Worker */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.partyWorker')}</label>
                <Input
                  placeholder={t('voterSurvey.partyWorker')}
                  value={formData.partyWorker}
                  onChange={(e) => handleInputChange('partyWorker', e.target.value)}
                />
              </div>

              {/* Problems */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.problems')}</label>
                <Textarea
                  placeholder={t('voterSurvey.problems')}
                  value={formData.problems}
                  onChange={(e) => handleInputChange('problems', e.target.value)}
                  rows={3}
                />
              </div>

              {/* Dead Status */}
              <div className="bg-white p-4 rounded-lg border">
                <div className="flex items-center gap-4">
                  <span className="font-medium">{t('voterSurvey.dead')}</span>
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
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.motherTongue')}</label>
                <Input
                  placeholder={t('voterSurvey.motherTongue')}
                  value={formData.motherTongue}
                  onChange={(e) => handleInputChange('motherTongue', e.target.value)}
                />
              </div>

              {/* House Hold Income */}
              <div>
                <label className="block text-sm font-medium text-muted-foreground mb-2">{t('voterSurvey.houseHoldIncome')}</label>
                <Input
                  placeholder={t('voterSurvey.houseHoldIncome')}
                  value={formData.houseHoldIncome}
                  onChange={(e) => handleInputChange('houseHoldIncome', e.target.value)}
                />
              </div>

              {/* Voted Previously */}
              <div className="bg-white p-4 rounded-lg border">
                <div className="flex items-center gap-4">
                  <span className="font-medium">{t('voterSurvey.votedPreviously')}</span>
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
                  <div className="font-medium">{t('voterSurvey.workerRating')}</div>
                  <div className="space-y-2">
                    {[{ key: 'Excellent', label: t('voterSurvey.excellent') }, { key: 'Good', label: t('voterSurvey.good') }, { key: 'Average', label: t('voterSurvey.average') }, { key: 'Worst/Bad', label: t('voterSurvey.worstBad') }].map((rating) => (
                      <label key={rating.key} className="flex items-center gap-2">
                        <input
                          type="radio"
                          name="workerRating"
                          value={rating.key}
                          checked={formData.workerRating === rating.key}
                          onChange={(e) => handleInputChange('workerRating', e.target.value)}
                          className="accent-primary"
                        />
                        {rating.label}
                      </label>
                    ))}
                  </div>
                </div>
              </div>

              {/* Save Button */}
              <Button onClick={handleSave} className="w-full bg-primary hover:bg-primary/90">
                <Save className="w-4 h-4 mr-2" />
                {t('voterSurvey.saveSurvey')}
              </Button>
            </div>
          </CardContent>
        </Card>
      </div>
    </div>
  );
};

export default SurveyFormView;