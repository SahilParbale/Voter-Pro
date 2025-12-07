import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import {
  ArrowLeft, ListChecks, ListTodo, Users, BarChart3
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';

interface BoothManagementViewProps {
  onBack: () => void;
  onSelect: (selection: string) => void;
}

const BoothManagementView = ({ onBack, onSelect }: BoothManagementViewProps) => {
  const { t } = useLanguage();

  const options = [
    { id: 'voting-complete', label: t('dashboard.votingCompleteList'), icon: ListChecks, color: 'bg-green-100 text-green-600' },
    { id: 'voting-pending', label: t('dashboard.pendingVotingList'), icon: ListTodo, color: 'bg-orange-100 text-orange-600' },
    { id: 'family-voting-list', label: t('dashboard.familyMemberVotingList'), icon: Users, color: 'bg-blue-100 text-blue-600' },
    { id: 'duplicate-voters-list', label: t('dashboard.duplicateVotersList'), icon: Users, color: 'bg-red-100 text-red-600' },
    { id: 'special-voters-list', label: t('dashboard.specialVotersList'), icon: Users, color: 'bg-purple-100 text-purple-600' },
    { id: 'party-worker-list', label: t('dashboard.partyWorkerVotersList'), icon: Users, color: 'bg-indigo-100 text-indigo-600' },
    { id: 'vote-completion-stats', label: t('dashboard.voteCompletionStats'), icon: BarChart3, color: 'bg-teal-100 text-teal-600' }
  ];

  return (
    <div className="min-h-screen bg-background">
      {/* Header - Government Portal Style */}
      <div className="bg-primary text-white p-4 border-b border-primary-dark">
        <div className="flex items-center gap-3">
          <Button
            variant="ghost"
            size="sm"
            onClick={onBack}
            className="text-white hover:bg-white/10"
          >
            <ArrowLeft className="w-4 h-4 text-blue-500" />
          </Button>
          <h1 className="text-lg font-semibold">{t('dashboard.boothMgt')}</h1>
        </div>
      </div>

      {/* Options Grid */}
      <div className="p-5 pb-24 custom-scrollbar">
        <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4">
          {options.map((option) => {
            const IconComponent = option.icon;
            return (
              <Card
                key={option.id}
                className="card-interactive group bg-white border-2 border-primary/20 hover:border-primary hover:shadow-lg transition-all duration-200"
                onClick={() => onSelect(option.id)}
              >
                <div className="p-4 flex items-center gap-3">
                  <div className={`w-8 h-8 ${option.color} rounded-lg flex items-center justify-center`}>
                    <IconComponent className="w-5 h-5 flex-shrink-0" />
                  </div>
                  <h3 className="font-bold text-base text-gray-800 leading-tight">
                    {option.label}
                  </h3>
                </div>
              </Card>
            );
          })}
        </div>
      </div>
    </div>
  );
};

export default BoothManagementView;