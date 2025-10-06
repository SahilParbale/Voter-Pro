import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { 
  ArrowLeft, ListChecks, ListTodo
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';

interface BoothManagementViewProps {
  onBack: () => void;
  onSelect: (selection: string) => void;
}

const BoothManagementView = ({ onBack, onSelect }: BoothManagementViewProps) => {
  const { t } = useLanguage();

  const options = [
    { id: 'voting-complete', label: 'Voting Complete List', icon: ListChecks, color: 'bg-green-600' },
    { id: 'voting-pending', label: 'Pending Voting List', icon: ListTodo, color: 'bg-yellow-600' }
  ];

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
          <h1 className="text-lg font-semibold">{t('dashboard.boothMgt')}</h1>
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
                onClick={() => onSelect(option.id)}
              >
                <div className="p-4 flex items-center gap-3">
                  <div className={`w-12 h-12 ${option.color} rounded-full flex items-center justify-center`}>
                    <IconComponent className="w-6 h-6 text-white" />
                  </div>
                  <div className="flex-1">
                    <h3 className="font-medium">{option.label}</h3>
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

export default BoothManagementView;