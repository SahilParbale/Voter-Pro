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
import { VoiceInput } from '@/components/VoiceInput';
import { useState } from 'react';

interface ReportsViewProps {
  onBack: () => void;
  onSearchSelect: (searchType: string) => void;
}

const ReportsView = ({ onBack, onSearchSelect }: ReportsViewProps) => {
  const { t } = useLanguage();
  const [searchQuery, setSearchQuery] = useState('');

  const reportOptions = [
    { id: 'advanced-search', label: 'Advanced Search', icon: SlidersHorizontal, color: 'bg-purple-100 text-purple-600' },
    { id: 'name', icon: User, color: 'bg-blue-100 text-blue-600' },
    { id: 'alphabetical', icon: Hash, color: 'bg-green-100 text-green-600' },
    { id: 'booth', icon: Building2, color: 'bg-orange-100 text-orange-600' },
    { id: 'age', icon: Calendar, color: 'bg-pink-100 text-pink-600' },
    { id: 'duplicate', icon: Users2, color: 'bg-red-100 text-red-600' },
    { id: 'mobile', icon: Phone, color: 'bg-indigo-100 text-indigo-600' },
    { id: 'address', icon: MapPin, color: 'bg-yellow-100 text-yellow-600' },
    { id: 'housenumber', label: 'House Number Wise', icon: Building, color: 'bg-teal-100 text-teal-600' },
    { id: 'lastname', icon: FileText, color: 'bg-gray-100 text-gray-600' },
    { id: 'caste', icon: Users, color: 'bg-cyan-100 text-cyan-600' },
    { id: 'favourwise', label: 'Favour Wise', icon: ThumbsUp, color: 'bg-amber-100 text-amber-600' },
    { id: 'nagar', icon: MapPinIcon, color: 'bg-lime-100 text-lime-600' },
    { id: 'society', icon: Home, color: 'bg-emerald-100 text-emerald-600' },
    { id: 'dead', icon: UserX, color: 'bg-rose-100 text-rose-600' },
    { id: 'birthday', icon: Cake, color: 'bg-violet-100 text-violet-600' },
    { id: 'role', icon: UserCheck, color: 'bg-sky-100 text-sky-600' },
    { id: 'nonvoters', icon: UserX, color: 'bg-slate-100 text-slate-600' },
    { id: 'survey', icon: ClipboardList, color: 'bg-zinc-100 text-zinc-600' },
    { id: 'visited', icon: Eye, color: 'bg-fuchsia-100 text-fuchsia-600' },
    { id: 'partyworker', icon: Users, color: 'bg-stone-100 text-stone-600' },
    { id: 'education', icon: GraduationCap, color: 'bg-blue-100 text-blue-600' },
    { id: 'profession', icon: Briefcase, color: 'bg-green-100 text-green-600' },
    { id: 'prabhag', icon: MessageSquare, color: 'bg-orange-100 text-orange-600' },
    { id: 'familyslip', icon: ClipboardList, color: 'bg-pink-100 text-pink-600' },
    { id: 'family', label: 'Family Members', icon: Users, color: 'bg-red-100 text-red-600' },
    { id: 'familymemberslip', label: 'Family Member Slip', icon: Users, color: 'bg-indigo-100 text-indigo-600' }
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
              <h1 className="text-2xl font-black text-white">{t('reports.allReports')}</h1>
              <p className="text-white/80 text-base font-semibold">Browse all available reports</p>
            </div>
          </div>

          {/* Search Bar */}
          <div className="relative">
            <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-white/60 z-10" />
            <VoiceInput
              placeholder="Search reports..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="pl-12 h-12 bg-white/10 border-white/20 text-white placeholder:text-white/60 backdrop-blur-md focus:bg-white/20 rounded-xl"
            />
          </div>
        </div>
      </div>

      {/* Reports Grid */}
      <div className="p-5 pb-24 custom-scrollbar">
        {filteredOptions.length === 0 ? (
          <div className="text-center py-12">
            <p className="text-base font-bold text-muted-foreground">No reports found</p>
          </div>
        ) : (
          <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4">
            {filteredOptions.map((option, index) => {
              const IconComponent = option.icon;
              return (
                <Card
                  key={option.id}
                  className="card-interactive group bg-white border-2 border-gray-200 hover:border-gray-300 hover:shadow-lg transition-all duration-200"
                  onClick={() => onSearchSelect(option.id)}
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
        )}
      </div>
    </div>
  );
};

export default ReportsView;