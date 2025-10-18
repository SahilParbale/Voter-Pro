import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import {
  ArrowLeft, Users, ThumbsUp, MessageSquare, Image, AlertTriangle, GraduationCap, Briefcase
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';

interface ElectionManagementViewProps {
  onBack: () => void;
  onSelect: (selection: string) => void;
}

const ElectionManagementView = ({ onBack, onSelect }: ElectionManagementViewProps) => {
  const { t } = useLanguage();

  const options = [
    { id: 'castallocation', icon: Users },
    { id: 'educationallocation', label: 'Education Allocation', icon: GraduationCap },
    { id: 'professionallocation', label: 'Profession Allocation', icon: Briefcase },
    { id: 'favour', label: 'Favour wise Allocation', icon: ThumbsUp },
    { id: 'sendMessage', label: 'Send Message to Voters', icon: MessageSquare },
    { id: 'createPoster', label: 'Create Poster', icon: Image },
    { id: 'prabhagProblems', label: 'Prabhag Problems', icon: AlertTriangle }
  ];

  const handleOptionClick = (id: string) => {
    if (id === 'createPoster') {
      toast({
        title: 'Coming Soon',
        description: 'This feature is under development and will be available shortly.',
      });
    } else {
      onSelect(id);
    }
  };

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
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('dashboard.electionMgt')}</h1>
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
                onClick={() => handleOptionClick(option.id)}
              >
                <div className="p-4 flex items-center gap-3">
                  <div className="w-8 h-8 bg-primary/10 rounded-lg flex items-center justify-center">
                    <IconComponent className="w-5 h-5 text-primary flex-shrink-0" />
                  </div>
                  <h3 className="font-semibold text-sm text-primary leading-tight">
                    {option.label || t(`reports.${option.id}`)}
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

export default ElectionManagementView;