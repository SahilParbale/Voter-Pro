import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { 
  ArrowLeft, User, Users, MapPin, Calendar, 
  Phone, Hash, FileText, Users2, MapPinIcon, SlidersHorizontal,
  Building2, Cake, UserCheck, UserX, ClipboardList,
  Eye, Briefcase, GraduationCap, MessageSquare,
  ThumbsUp, Home, Search, Building
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { Input } from '@/components/ui/input';
import { useState } from 'react';

interface ReportsViewProps {
  onBack: () => void;
  onSearchSelect: (searchType: string) => void;
}

const ReportsView = ({ onBack, onSearchSelect }: ReportsViewProps) => {
  const { t } = useLanguage();
  const [searchQuery, setSearchQuery] = useState('');

  const reportOptions = [
    { id: 'advanced-search', label: 'Advanced Search', icon: SlidersHorizontal },
    { id: 'name', icon: User },
    { id: 'alphabetical', icon: Hash },
    { id: 'booth', icon: Building2 },
    { id: 'age', icon: Calendar },
    { id: 'duplicate', icon: Users2 },
    { id: 'mobile', icon: Phone },
    { id: 'address', icon: MapPin },
    { id: 'housenumber', label: 'House Number Wise', icon: Building },
    { id: 'lastname', icon: FileText },
    { id: 'caste', icon: Users }, 
    { id: 'favourwise', label: 'Favour Wise', icon: ThumbsUp },
    { id: 'nagar', icon: MapPinIcon },
    { id: 'society', icon: Home },
    { id: 'dead', icon: UserX },
    { id: 'birthday', icon: Cake },
    { id: 'role', icon: UserCheck },
    { id: 'nonvoters', icon: UserX },
    { id: 'survey', icon: ClipboardList },
    { id: 'visited', icon: Eye },
    { id: 'partyworker', icon: Users },
    { id: 'education', icon: GraduationCap },
    { id: 'profession', icon: Briefcase },
    { id: 'prabhag', icon: MessageSquare },
    { id: 'familyslip', icon: ClipboardList },
    { id: 'family', label: 'Family Members', icon: Users }
  ];

  const filteredOptions = reportOptions.filter(option => {
    const label = option.label || t(`reports.${option.id}`);
    return label.toLowerCase().includes(searchQuery.toLowerCase());
  });

  return (
    <div className="min-h-screen bg-gradient-to-br from-background via-secondary/30 to-background">
      {/* Modern Header */}
      <div className="app-header safe-area-inset-top">
        <div className="p-5 pb-6">
          <div className="flex items-center gap-3 mb-4">
            <Button
              variant="glass"
              size="icon"
              onClick={onBack}
            >
              <ArrowLeft className="w-5 h-5" />
            </Button>
            <div>
              <h1 className="text-2xl font-bold text-white">{t('reports.allReports')}</h1>
              <p className="text-white/80 text-sm">Browse all available reports</p>
            </div>
          </div>

          {/* Search Bar */}
          <div className="relative">
            <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-white/60" />
            <Input
              type="text"
              placeholder="Search reports..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="w-full pl-12 h-12 bg-white/10 border-white/20 text-white placeholder:text-white/60 backdrop-blur-md focus:bg-white/20 rounded-xl"
            />
          </div>
        </div>
      </div>

      {/* Reports Grid */}
      <div className="p-5 pb-24 custom-scrollbar">
        {filteredOptions.length === 0 ? (
          <div className="text-center py-12">
            <p className="text-muted-foreground">No reports found</p>
          </div>
        ) : (
          <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4">
            {filteredOptions.map((option, index) => {
              const IconComponent = option.icon;
              return (
                <Card
                  key={option.id}
                  className="card-interactive group bg-white border-2 border-primary/20 hover:border-primary hover:shadow-lg transition-all duration-200"
                  onClick={() => onSearchSelect(option.id)}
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
        )}
      </div>
    </div>
  );
};

export default ReportsView;