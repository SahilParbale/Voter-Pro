import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { 
  Home, 
  FileText, 
  Settings, 
  UserCheck, 
  BarChart, 
  MessageSquare,
  MapPin,
  Info
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';

interface BottomNavBarProps {
  currentView: string;
  onNavigate: (view: string) => void;
}

const BottomNavBar = ({ currentView, onNavigate }: BottomNavBarProps) => {
  const { t } = useLanguage();

  const navItems = [
    { id: 'dashboard', icon: Home, label: t('dashboard.title') },
    { id: 'reports', icon: FileText, label: t('reports.allReports') },
    { id: 'statistics', icon: BarChart, label: t('statistics.title') },
    { id: 'userMgt', icon: UserCheck, label: t('dashboard.userMgt') },
    { id: 'query', icon: MessageSquare, label: t('query.title') },
    { id: 'map', icon: MapPin, label: t('dashboard.map') },
    { id: 'settings', icon: Settings, label: t('settings.title') },
    { id: 'about', icon: Info, label: t('dashboard.about') },
  ];

  // Filter to show only main navigation items
  const mainNavItems = navItems.filter(item => 
    ['dashboard', 'reports', 'statistics', 'userMgt', 'settings'].includes(item.id)
  );

  return (
    <div className="fixed bottom-0 left-0 right-0 bg-background border-t border-border z-50">
      <div className="flex justify-around items-center p-2 bg-white/90 backdrop-blur-md">
        {mainNavItems.map((item) => {
          const Icon = item.icon;
          const isActive = currentView === item.id;
          
          return (
            <Button
              key={item.id}
              variant={isActive ? "default" : "ghost"}
              size="sm"
              className={`flex flex-col items-center justify-center h-14 w-14 p-0 rounded-xl ${
                isActive 
                  ? 'bg-primary text-white' 
                  : 'text-muted-foreground hover:bg-secondary'
              }`}
              onClick={() => onNavigate(item.id)}
            >
              <Icon className="w-5 h-5 mb-1" />
              <span className="text-xs font-medium">{item.label}</span>
            </Button>
          );
        })}
      </div>
    </div>
  );
};

export default BottomNavBar;