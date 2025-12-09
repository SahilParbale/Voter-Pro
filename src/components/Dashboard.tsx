import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';

import {
  Users, Search, MapPin, Calendar, Hash, Phone,
  Building, Heart, Home, Skull, Gift, UserX,
  Shield, List, CheckCircle, Briefcase, GraduationCap, LogOut,
  FileSpreadsheet, Settings, Info, Download, Upload,
  BarChart, UserCheck, Vote, HelpCircle, Globe, RefreshCw, Languages,
  ChevronLeft, ChevronRight
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';

interface User {
  name: string;
  mobile: string;
  email?: string;
}

interface DashboardProps {
  user: User;
  onSearchSelect: (searchType: string) => void;
  onViewSelect: (viewType: string, data?: any) => void;
  onLogout: () => void;
}

const Dashboard = ({ user, onSearchSelect, onViewSelect, onLogout }: DashboardProps) => {
  const [showSettings, setShowSettings] = useState(false);
  const [showReportOptions, setShowReportOptions] = useState(false);
  const [currentBannerIndex, setCurrentBannerIndex] = useState(0);
  const { language, setLanguage, t } = useLanguage();

  // Banner images for ads/announcements
  const bannerImages = [
    {
      id: 1,
      image: '/banner 1.jpeg'
    },
    {
      id: 2,
      image: '/banner 2.jpeg'
    },
    {
      id: 3,
      image: '/banner 3.jpeg'
    },
    {
      id: 4,
      image: '/Banner 4.jpeg'
    }
  ];

  // Auto-scroll banner every 4 seconds
  useEffect(() => {
    const interval = setInterval(() => {
      setCurrentBannerIndex((prevIndex) =>
        prevIndex === bannerImages.length - 1 ? 0 : prevIndex + 1
      );
    }, 4000);

    return () => clearInterval(interval);
  }, [bannerImages.length]);

  const nextBanner = () => {
    setCurrentBannerIndex((prevIndex) =>
      prevIndex === bannerImages.length - 1 ? 0 : prevIndex + 1
    );
  };

  const prevBanner = () => {
    setCurrentBannerIndex((prevIndex) =>
      prevIndex === 0 ? bannerImages.length - 1 : prevIndex - 1
    );
  };

  const goToBanner = (index: number) => {
    setCurrentBannerIndex(index);
  };

  const mainOptions = [
    { id: 'report', label: t('dashboard.report'), icon: FileSpreadsheet },
    { id: 'userMgt', label: t('dashboard.userMgt'), icon: UserCheck },
    { id: 'statistics', label: t('dashboard.statistics'), icon: BarChart },
    { id: 'boothMgt', label: t('dashboard.boothMgt'), icon: Building },
    { id: 'survey', label: t('dashboard.survey'), icon: List },
    { id: 'electionMgt', label: t('dashboard.electionMgt'), icon: Vote },
    { id: 'query', label: t('dashboard.query'), icon: HelpCircle },
    { id: 'settings', label: t('dashboard.settings'), icon: Settings },
    { id: 'about', label: t('dashboard.about'), icon: Info },
    { id: 'map', label: t('dashboard.map'), icon: MapPin }
  ];

  const reportOptions = [
    { id: 'name', label: t('search.nameWise'), icon: Users, color: 'bg-primary' },
    { id: 'alphabetical', label: t('search.alphabetical'), icon: Search, color: 'bg-accent' },
    { id: 'booth', label: t('search.boothWise'), icon: MapPin, color: 'bg-success' },
    { id: 'age', label: t('search.ageWise'), icon: Hash, color: 'bg-warning' },
    { id: 'address', label: t('search.addressWise'), icon: Home, color: 'bg-primary' },
    { id: 'lastname', label: t('search.lastNameWise'), icon: Users, color: 'bg-accent' },
    { id: 'mobile', label: t('search.mobileNo'), icon: Phone, color: 'bg-success' },
    { id: 'caste', label: t('search.casteWise'), icon: Shield, color: 'bg-warning' },
    { id: 'nagar', label: t('search.nagarWise'), icon: Building, color: 'bg-primary' },
    { id: 'society', label: t('search.societyWise'), icon: Home, color: 'bg-accent' },
    { id: 'dead', label: t('search.deadWise'), icon: Skull, color: 'bg-muted' },
    { id: 'birthday', label: t('search.birthdayList'), icon: Gift, color: 'bg-success' },
    { id: 'nonvoters', label: t('search.nonVotersList'), icon: UserX, color: 'bg-warning' },
    { id: 'role', label: t('search.roleList'), icon: Shield, color: 'bg-primary' },
    { id: 'visited', label: t('search.visitedList'), icon: CheckCircle, color: 'bg-success' },
    { id: 'party', label: t('search.partyWorker'), icon: Users, color: 'bg-warning' },
    { id: 'education', label: t('search.education'), icon: GraduationCap, color: 'bg-primary' },
    { id: 'profession', label: t('search.profession'), icon: Briefcase, color: 'bg-accent' }
  ];

  return (
    <div className="min-h-screen bg-gradient-to-br from-background via-secondary/30 to-background">
      {/* Modern App Header */}
      <div className="app-header safe-area-inset-top">
        <div className="p-3">
          <div className="flex items-center justify-between">
            <div className="flex-1">
              <h1 className="text-lg font-bold text-white">{t('dashboard.title')}</h1>
              <p className="text-white/90 text-xs">{t('dashboard.welcome')}, {user.name}</p>
            </div>
            <div className="flex items-center gap-2">
              <Select value={language} onValueChange={(value: 'en' | 'mr') => setLanguage(value)}>
                <SelectTrigger className="w-auto h-9 bg-white/10 border-white/20 text-white backdrop-blur-md hover:bg-white/20">
                  <SelectValue>
                    {language === 'en' ? t('language.english') : t('language.marathi')}
                  </SelectValue>
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="en">{t('language.english')}</SelectItem>
                  <SelectItem value="mr">{t('language.marathi')}</SelectItem>
                </SelectContent>
              </Select>
              <Button
                variant="glass"
                size="icon-sm"
                onClick={() => setShowSettings(!showSettings)}
              >
                <Settings className="w-4 h-4" />
              </Button>
              <Button
                variant="glass"
                size="icon-sm"
                onClick={onLogout}
              >
                <LogOut className="w-4 h-4" />
              </Button>
            </div>
          </div>
        </div>

        {/* Quick Actions Drawer */}
        {showSettings && (
          <div className="bg-white/10 backdrop-blur-md border-t border-white/20 p-4 animate-slide-in-down">
            <div className="grid grid-cols-2 gap-2">
              <Button
                variant="glass"
                size="sm"
                onClick={() => onSearchSelect('import')}
                className="justify-start"
              >
                <Upload className="w-4 h-4 mr-2" />
                {t('action.importData')}
              </Button>
              <Button
                variant="glass"
                size="sm"
                onClick={() => onSearchSelect('export')}
                className="justify-start"
              >
                <Download className="w-4 h-4 mr-2" />
                {t('action.exportData')}
              </Button>
              <Button
                variant="glass"
                size="sm"
                onClick={() => onSearchSelect('about')}
                className="justify-start"
              >
                <Info className="w-4 h-4 mr-2" />
                {t('action.about')}
              </Button>
              <Button
                variant="glass"
                size="sm"
                onClick={onLogout}
                className="justify-start"
              >
                <LogOut className="w-4 h-4 mr-2" />
                {t('action.logout')}
              </Button>
            </div>
          </div>
        )}
      </div>

      {/* Auto-Scrolling Banner Section */}
      <div className="bg-background border-b border-border">
        <div className="relative mx-4 my-3">
          {/* Banner Container */}
          <div className="relative overflow-hidden rounded-lg">
            {/* Banner Slides */}
            <div
              className="flex transition-transform duration-500 ease-out"
              style={{ transform: `translateX(-${currentBannerIndex * 100}%)` }}
            >
              {bannerImages.map((banner) => (
                <div
                  key={banner.id}
                  className="min-w-full"
                >
                  <div className={`bg-background h-32 md:h-40 flex items-center justify-center text-white rounded-lg relative overflow-hidden`}>
                    <div className="absolute inset-0">
                      <img
                        src={banner.image}
                        alt={`Banner ${banner.id}`}
                        className="w-full h-full object-cover"
                      />
                    </div>
                  </div>
                </div>
              ))}
            </div>

            {/* Navigation Arrows */}
            <button
              onClick={prevBanner}
              className="absolute left-2 top-1/2 -translate-y-1/2 bg-white/20 hover:bg-white/30 backdrop-blur-sm text-white p-1.5 rounded-full transition-all"
              aria-label="Previous banner"
            >
              <ChevronLeft className="w-5 h-5" />
            </button>
            <button
              onClick={nextBanner}
              className="absolute right-2 top-1/2 -translate-y-1/2 bg-white/20 hover:bg-white/30 backdrop-blur-sm text-white p-1.5 rounded-full transition-all"
              aria-label="Next banner"
            >
              <ChevronRight className="w-5 h-5" />
            </button>

            {/* Dots Indicator */}
            <div className="absolute bottom-3 left-1/2 -translate-x-1/2 flex gap-2">
              {bannerImages.map((_, index) => (
                <button
                  key={index}
                  onClick={() => goToBanner(index)}
                  className={`w-2 h-2 rounded-full transition-all ${index === currentBannerIndex
                    ? 'bg-white w-6'
                    : 'bg-white/50 hover:bg-white/75'
                    }`}
                  aria-label={`Go to banner ${index + 1}`}
                />
              ))}
            </div>
          </div>
        </div>
      </div>

      {/* Dashboard Grid */}
      <div className="p-4 pb-24 custom-scrollbar">
        {!showReportOptions ? (
          <>
            <div className="mb-4 animate-fade-in">
              <h2 className="text-2xl font-black text-foreground mb-2">{t('dashboard.mainDashboard')}</h2>
              <p className="text-base font-semibold text-muted-foreground">{t('dashboard.selectOption')}</p>
            </div>

            <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-3">
              {mainOptions.map((option, index) => {
                const Icon = option.icon;
                return (
                  <Card
                    key={option.id}
                    className="card-interactive group"
                    onClick={() => {
                      if (option.id === 'report') {
                        onViewSelect('reports');
                      } else {
                        onViewSelect(option.id);
                      }
                    }}
                  >
                    <div className="p-5 flex flex-col items-center justify-center gap-3">
                      <div className="w-12 h-12 bg-primary/10 rounded-lg flex items-center justify-center">
                        {option.id === 'report' ? (
                          <img src="/report.png" alt="Report" className="shadow-lg" />
                        ) : option.id === 'userMgt' ? (
                          <img src="/user%20mgt%20logo.png" alt="User Management" className="shadow-lg" />
                        ) : option.id === 'statistics' ? (
                          <img src="/Statistic logo.png" alt="Statistics" className="shadow-lg" />
                        ) : option.id === 'electionMgt' ? (
                          <img src="/Election mgt logo.png" alt="Election Management" className="shadow-lg" />
                        ) : option.id === 'settings' ? (
                          <img src="/Setting logo.jpeg" alt="Settings" className="shadow-lg" />
                        ) : option.id === 'about' ? (
                          <img src="/about us logo .png" alt="About Us" className="shadow-lg" />
                        ) : option.id === 'boothMgt' ? (
                          <img src="/booth mgt.jpeg" alt="Booth Management" className="shadow-lg" />
                        ) : option.id === 'survey' ? (
                          <img src="/survey logo .png" alt="Survey" className="shadow-lg" />
                        ) : option.id === 'query' ? (
                          <img src="/query logo.jpeg" alt="Query" className="shadow-lg" />
                        ) : (
                          <Icon className="w-7 h-7 text-primary" />
                        )}
                      </div>
                      <h3 className="font-bold text-base text-foreground text-center leading-tight">{option.label}</h3>
                    </div>
                  </Card>
                );
              })}
            </div>
          </>
        ) : (
          <>
            <div className="mb-4 animate-fade-in">
              <Button
                variant="outline"
                onClick={() => setShowReportOptions(false)}
                className="mb-3 font-bold text-base"
              >
                {t('dashboard.backToMain')}
              </Button>
              <h2 className="text-2xl font-black text-foreground mb-2">{t('dashboard.reportsSearch')}</h2>
              <p className="text-base font-semibold text-muted-foreground">{t('dashboard.selectCategory')}</p>
            </div>

            <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4">
              {reportOptions.map((option, index) => {
                const Icon = option.icon;
                return (
                  <Card
                    key={option.id}
                    className="card-interactive group"
                    style={{ animationDelay: `${index * 30}ms` }}
                    onClick={() => onSearchSelect(option.id)}
                  >
                    <div className="p-5">
                      <div className={`inline-flex items-center justify-center w-12 h-12 rounded-xl ${option.color} text-white mb-3 shadow-md group-hover:scale-110 transition-transform duration-300`}>
                        <Icon className="w-6 h-6" />
                      </div>
                      <h3 className="font-bold text-base text-foreground group-hover:text-primary transition-colors">{option.label}</h3>
                    </div>
                  </Card>
                );
              })}
            </div>
          </>
        )}
      </div>
    </div>
  );
};

export default Dashboard;