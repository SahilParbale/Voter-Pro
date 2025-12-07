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
    { id: 'castallocation', icon: Users, color: 'bg-blue-100 text-blue-600' },
    { id: 'educationallocation', label: t('dashboard.educationAllocation'), icon: GraduationCap, color: 'bg-purple-100 text-purple-600' },
    { id: 'professionallocation', label: t('dashboard.professionAllocation'), icon: Briefcase, color: 'bg-green-100 text-green-600' },
    { id: 'favourallocation', label: t('dashboard.favourAllocation'), icon: ThumbsUp, color: 'bg-amber-100 text-amber-600' },
    { id: 'sendMessage', label: t('dashboard.sendMessage'), icon: MessageSquare, color: 'bg-indigo-100 text-indigo-600' },
    { id: 'createPoster', label: t('dashboard.createPoster'), icon: Image, color: 'bg-pink-100 text-pink-600' },
    { id: 'prabhagProblems', label: t('dashboard.prabhagProblems'), icon: AlertTriangle, color: 'bg-red-100 text-red-600' }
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
                  <div className={`w-8 h-8 ${option.color} rounded-lg flex items-center justify-center`}>
                    <IconComponent className="w-5 h-5 flex-shrink-0" />
                  </div>
                  <h3 className="font-bold text-base text-gray-800 leading-tight">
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