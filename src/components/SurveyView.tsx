import { useState } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import {
  ArrowLeft, FileText, Users, Building, Plus, Search,
  CheckCircle, Clock, User, Phone, MapPin
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';

interface SurveyViewProps {
  onBack: () => void;
  onSurveySelect: (surveyType: string) => void;
}

const SurveyView = ({ onBack, onSurveySelect }: SurveyViewProps) => {
  const { t } = useLanguage();
  const [activeTab, setActiveTab] = useState('nonvoter');
  const [searchTerm, setSearchTerm] = useState('');
  const [showSurveyForm, setShowSurveyForm] = useState(false);

  // Survey form state
  const [surveyData, setSurveyData] = useState({
    voterName: '',
    mobile: '',
    address: '',
    profession: '',
    issues: '',
    politicalPreference: '',
    likelyToVote: '',
    suggestions: ''
  });

  const handleSurveySubmit = () => {
    // In real app, save to database
    toast({
      title: t('survey.surveySubmitted'),
      description: t('survey.surveyDataSaved'),
    });
    setShowSurveyForm(false);
    setSurveyData({
      voterName: '',
      mobile: '',
      address: '',
      profession: '',
      issues: '',
      politicalPreference: '',
      likelyToVote: '',
      suggestions: ''
    });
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
          <h1 className="text-lg font-semibold">{t('survey.title')}</h1>
          <div className="ml-auto">
            <Button
              variant="ghost"
              size="sm"
              onClick={() => setShowSurveyForm(true)}
              className="text-primary-foreground hover:bg-white/10"
            >
              <Plus className="w-4 h-4 mr-2" />
              {t('survey.newSurvey')}
            </Button>
          </div>
        </div>
      </div>

      <div className="p-4">
        <Tabs value={activeTab} onValueChange={setActiveTab} className="space-y-4">
          <TabsList className="grid w-full grid-cols-3">
            <TabsTrigger value="nonvoter">{t('survey.nonVoter')}</TabsTrigger>
            <TabsTrigger value="namewise">{t('survey.nameWise')}</TabsTrigger>
            <TabsTrigger value="societywise">{t('survey.societyWise')}</TabsTrigger>
          </TabsList>

          <TabsContent value="nonvoter" className="space-y-4">
            {!showSurveyForm ? (
              <Card className="card-elevated p-6 border-border">
                <div className="flex items-center justify-between mb-6">
                  <h3 className="text-lg font-semibold">{t('survey.nonVoterSurvey')}</h3>
                  <Button onClick={() => setShowSurveyForm(true)} className="btn-dashboard">
                    <Plus className="w-4 h-4 mr-2" />
                    {t('survey.createSurvey')}
                  </Button>
                </div>

                <div className="text-center py-12">
                  <FileText className="w-16 h-16 text-muted-foreground mx-auto mb-4" />
                  <h3 className="text-lg font-semibold text-foreground mb-2">{t('survey.noSurveysAvailable')}</h3>
                  <p className="text-muted-foreground">{t('survey.clickCreateSurvey')}</p>
                </div>
              </Card>
            ) : (
              <Card className="card-elevated p-6 border-border">
                <div className="flex items-center justify-between mb-6">
                  <h3 className="text-lg font-semibold">{t('survey.nonVoterSurveyForm')}</h3>
                  <Button
                    variant="outline"
                    onClick={() => setShowSurveyForm(false)}
                  >
                    {t('survey.cancel')}
                  </Button>
                </div>

                <div className="grid grid-cols-1 md:grid-cols-2 gap-4 mb-6">
                  <div>
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('survey.voterName')} *
                    </label>
                    <Input
                      value={surveyData.voterName}
                      onChange={(e) => setSurveyData({ ...surveyData, voterName: e.target.value })}
                      placeholder={t('survey.enterFullName')}
                    />
                  </div>

                  <div>
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('survey.mobileNumber')} *
                    </label>
                    <Input
                      value={surveyData.mobile}
                      onChange={(e) => setSurveyData({ ...surveyData, mobile: e.target.value })}
                      placeholder={t('survey.enterMobileNumber')}
                    />
                  </div>

                  <div className="md:col-span-2">
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('survey.address')} *
                    </label>
                    <Textarea
                      value={surveyData.address}
                      onChange={(e) => setSurveyData({ ...surveyData, address: e.target.value })}
                      placeholder={t('survey.enterCompleteAddress')}
                      rows={2}
                    />
                  </div>

                  <div>
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('survey.profession')}
                    </label>
                    <Input
                      value={surveyData.profession}
                      onChange={(e) => setSurveyData({ ...surveyData, profession: e.target.value })}
                      placeholder={t('survey.enterProfession')}
                    />
                  </div>

                  <div>
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('survey.politicalPreference')}
                    </label>
                    <Select
                      value={surveyData.politicalPreference}
                      onValueChange={(value) => setSurveyData({ ...surveyData, politicalPreference: value })}
                    >
                      <SelectTrigger>
                        <SelectValue placeholder={t('survey.selectPreference')} />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="party1">{t('survey.party1')}</SelectItem>
                        <SelectItem value="party2">{t('survey.party2')}</SelectItem>
                        <SelectItem value="independent">{t('survey.independent')}</SelectItem>
                        <SelectItem value="undecided">{t('survey.undecided')}</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>

                  <div>
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('survey.likelyToVote')}
                    </label>
                    <Select
                      value={surveyData.likelyToVote}
                      onValueChange={(value) => setSurveyData({ ...surveyData, likelyToVote: value })}
                    >
                      <SelectTrigger>
                        <SelectValue placeholder={t('survey.selectLikelihood')} />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="definitely">{t('survey.definitely')}</SelectItem>
                        <SelectItem value="probably">{t('survey.probably')}</SelectItem>
                        <SelectItem value="maybe">{t('survey.maybe')}</SelectItem>
                        <SelectItem value="unlikely">{t('survey.unlikely')}</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>

                  <div>
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('survey.mainIssues')}
                    </label>
                    <Textarea
                      value={surveyData.issues}
                      onChange={(e) => setSurveyData({ ...surveyData, issues: e.target.value })}
                      placeholder={t('survey.enterMainConcerns')}
                      rows={2}
                    />
                  </div>

                  <div className="md:col-span-2">
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('survey.suggestions')}
                    </label>
                    <Textarea
                      value={surveyData.suggestions}
                      onChange={(e) => setSurveyData({ ...surveyData, suggestions: e.target.value })}
                      placeholder={t('survey.enterSuggestions')}
                      rows={3}
                    />
                  </div>
                </div>

                <div className="flex gap-4">
                  <Button onClick={handleSurveySubmit} className="btn-dashboard flex-1">
                    <CheckCircle className="w-4 h-4 mr-2" />
                    {t('survey.submitSurvey')}
                  </Button>
                  <Button variant="outline" onClick={() => setShowSurveyForm(false)} className="flex-1">
                    {t('survey.cancel')}
                  </Button>
                </div>
              </Card>
            )}
          </TabsContent>

          <TabsContent value="namewise" className="space-y-4">
            <Card className="card-elevated p-6 border-border">
              <div className="text-center py-12">
                <Users className="w-16 h-16 text-muted-foreground mx-auto mb-4" />
                <h3 className="text-lg font-semibold text-foreground mb-2">{t('survey.conductNameWiseSurvey')}</h3>
                <p className="text-muted-foreground mb-6">{t('survey.searchAndSelectVoters')}</p>
                <Button onClick={() => onSurveySelect('name-wise-selection')}>
                  <Search className="w-4 h-4 mr-2" />
                  {t('survey.startSelectingVoters')}
                </Button>
              </div>
            </Card>
          </TabsContent>

          <TabsContent value="societywise" className="space-y-4">
            <Card className="card-elevated p-6 border-border">
              <div className="flex items-center justify-between mb-6">
                <h3 className="text-lg font-semibold">{t('survey.societyWiseSurveyList')}</h3>
                <Building className="w-5 h-5 text-muted-foreground" />
              </div>

              <div className="text-center py-12">
                <Clock className="w-16 h-16 text-muted-foreground mx-auto mb-4" />
                <h3 className="text-lg font-semibold text-foreground mb-2">{t('survey.comingSoon')}</h3>
                <p className="text-muted-foreground">{t('survey.societyWiseFuture')}</p>
              </div>
            </Card>
          </TabsContent>
        </Tabs>

        {/* Recent Surveys */}
        <Card className="card-elevated p-6 border-border mt-6">
          <h3 className="text-lg font-semibold mb-4">{t('survey.recentSurveyActivity')}</h3>
          <div className="space-y-3">
            <div className="flex items-center gap-3 p-3 bg-muted rounded-lg">
              <User className="w-5 h-5 text-primary" />
              <div className="flex-1">
                <div className="flex items-center justify-between">
                  <div className="text-sm font-medium">राज कुमार शर्मा</div>
                  <div className="text-xs text-muted-foreground">2 hours ago</div>
                </div>
                <div className="text-xs text-muted-foreground">{t('survey.surveyCompleted')} by Volunteer Team</div>
              </div>
              <CheckCircle className="w-5 h-5 text-primary" />
            </div>

            <div className="flex items-center gap-3 p-3 bg-muted rounded-lg">
              <User className="w-5 h-5 text-primary" />
              <div className="flex-1">
                <div className="flex items-center justify-between">
                  <div className="text-sm font-medium">सुनीता देवी</div>
                  <div className="text-xs text-muted-foreground">1 day ago</div>
                </div>
                <div className="text-xs text-muted-foreground">{t('survey.surveyCompleted')} by Field Worker</div>
              </div>
              <CheckCircle className="w-5 h-5 text-primary" />
            </div>

            <div className="flex items-center gap-3 p-3 bg-muted rounded-lg">
              <User className="w-5 h-5 text-primary" />
              <div className="flex-1">
                <div className="flex items-center justify-between">
                  <div className="text-sm font-medium">अमित वर्मा</div>
                  <div className="text-xs text-muted-foreground">2 days ago</div>
                </div>
                <div className="text-xs text-muted-foreground">{t('survey.surveyPending')}</div>
              </div>
              <Clock className="w-5 h-5 text-primary" />
            </div>
          </div>
        </Card>
      </div>
    </div>
  );
};

export default SurveyView;