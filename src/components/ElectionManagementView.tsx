import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import {
  ArrowLeft, Users, ThumbsUp, MessageSquare, Image, AlertTriangle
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
    { id: 'castallocation', icon: Users, color: 'bg-red-600' },
    { id: 'favour', label: 'Favour wise Allocation', icon: ThumbsUp, color: 'bg-red-600' },
    { id: 'sendMessage', label: 'Send Message to Voters', icon: MessageSquare, color: 'bg-blue-600' },
    { id: 'createPoster', label: 'Create Poster', icon: Image, color: 'bg-green-600' },
    { id: 'prabhagProblems', label: 'Prabhag Problems', icon: AlertTriangle, color: 'bg-orange-500' }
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
      {/* Header */}
      <div className="bg-gradient-to-r from-red-600 to-red-700 text-white p-4">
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
      <div className="p-4">
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {options.map((option) => {
            const IconComponent = option.icon;
            return (
              <Card
                key={option.id}
                className="overflow-hidden cursor-pointer hover:shadow-lg transition-shadow"
                onClick={() => handleOptionClick(option.id)}
              >
                <div className="p-4 flex items-center gap-3">
                  <div className={`w-12 h-12 ${option.color} rounded-full flex items-center justify-center`}>
                    <IconComponent className="w-6 h-6 text-white" />
                  </div>
                  <div className="flex-1">
                    <h3 className="font-medium text-sm">
                      {option.label || t(`reports.${option.id}`)}
                    </h3>
                  </div>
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