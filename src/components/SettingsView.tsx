import { useState } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Switch } from '@/components/ui/switch';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import {
  ArrowLeft, Settings, User, Bell, Shield, Database,
  Smartphone, Globe, Save, RefreshCw
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { useTheme } from '@/components/ThemeProvider';

interface SettingsViewProps {
  onBack: () => void;
}

const SettingsView = ({ onBack }: SettingsViewProps) => {
  const { t, language, setLanguage } = useLanguage();
  const { theme, setTheme } = useTheme();
  const [activeTab, setActiveTab] = useState('general');

  // Settings state
  const [settings, setSettings] = useState({
    // General Settings
    appName: 'Voter Management System',
    organization: 'Political Party Organization',
    defaultLanguage: language,

    // Notification Settings
    pushNotifications: true,
    emailNotifications: false,
    smsNotifications: true,
    surveyReminders: true,

    // Security Settings
    autoLogout: true,
    logoutTime: '30',
    twoFactorAuth: false,
    biometricAuth: false,

    // Data Settings
    autoBackup: true,
    backupFrequency: 'daily',
    dataRetention: '365',
    exportFormat: 'excel'
  });

  const handleSave = () => {
    toast({
      title: t('settings.settingsSaved'),
      description: t('settings.settingsSavedDesc'),
    });
  };

  const handleLanguageChange = (newLanguage: 'en' | 'mr' | 'ta') => {
    setLanguage(newLanguage);
    setSettings({ ...settings, defaultLanguage: newLanguage });
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-background via-secondary/30 to-background">
      {/* Modern Header */}
      <div className="app-header safe-area-inset-top">
        <div className="p-5 pb-6">
          <div className="flex items-center gap-3">
            <Button
              variant="glass"
              size="icon"
              onClick={onBack}
            >
              <ArrowLeft className="w-5 h-5" />
            </Button>
            <div className="flex-1">
              <h1 className="text-2xl font-bold text-white flex items-center gap-3">
                <Settings className="w-6 h-6" />
                {t('settings.title')}
              </h1>
              <p className="text-white/80 text-sm">{t('settings.subtitle')}</p>
            </div>
            <Button
              variant="glass"
              size="sm"
              onClick={handleSave}
            >
              <Save className="w-4 h-4 mr-2" />
              {t('settings.save')}
            </Button>
          </div>
        </div>
      </div>

      <div className="p-5 pb-24 custom-scrollbar">
        <Tabs value={activeTab} onValueChange={setActiveTab} className="space-y-6">
          <TabsList className="flex w-full overflow-x-auto p-1 bg-secondary rounded-2xl no-scrollbar justify-start">
            <TabsTrigger value="general" className="rounded-xl flex-shrink-0 px-4">{t('settings.tab.general')}</TabsTrigger>
            <TabsTrigger value="notifications" className="rounded-xl flex-shrink-0 px-4">{t('settings.tab.notifications')}</TabsTrigger>
            <TabsTrigger value="security" className="rounded-xl flex-shrink-0 px-4">{t('settings.tab.security')}</TabsTrigger>
            <TabsTrigger value="data" className="rounded-xl flex-shrink-0 px-4">{t('settings.tab.data')}</TabsTrigger>
          </TabsList>

          <TabsContent value="general" className="space-y-4 animate-fade-in">
            <Card className="card-elevated p-6">
              <div className="flex items-center gap-3 mb-6 border-b pb-3">
                <Settings className="w-5 h-5 text-primary" />
                <h3 className="text-lg font-semibold">{t('settings.general.title')}</h3>
              </div>

              <div className="space-y-4">
                <div>
                  <label className="text-sm font-medium text-foreground mb-2 block">
                    {t('settings.general.appName')}
                  </label>
                  <Input
                    value={settings.appName}
                    onChange={(e) => setSettings({ ...settings, appName: e.target.value })}
                  />
                </div>

                <div>
                  <label className="text-sm font-medium text-foreground mb-2 block">
                    {t('settings.general.orgName')}
                  </label>
                  <Input
                    value={settings.organization}
                    onChange={(e) => setSettings({ ...settings, organization: e.target.value })}
                  />
                </div>

                <div>
                  <label className="text-sm font-medium text-foreground mb-2 block">
                    {t('settings.general.defaultLanguage')}
                  </label>
                  <Select value={settings.defaultLanguage} onValueChange={handleLanguageChange}>
                    <SelectTrigger>
                      <SelectValue />
                    </SelectTrigger>
                    <SelectContent>
                      <SelectItem value="en">English</SelectItem>
                      <SelectItem value="mr">मराठी (Marathi)</SelectItem>
                      <SelectItem value="ta">தமிழ் (Tamil)</SelectItem>
                    </SelectContent>
                  </Select>
                </div>

                <div>
                  <label className="text-sm font-medium text-foreground mb-2 block">
                    {t('settings.general.themePreference')}
                  </label>
                  <Select value={theme} onValueChange={setTheme}>
                    <SelectTrigger>
                      <SelectValue />
                    </SelectTrigger>
                    <SelectContent>
                      <SelectItem value="light">{t('settings.general.theme.light')}</SelectItem>
                      <SelectItem value="dark">{t('settings.general.theme.dark')}</SelectItem>
                      <SelectItem value="system">{t('settings.general.theme.system')}</SelectItem>
                    </SelectContent>
                  </Select>
                </div>
              </div>
            </Card>
          </TabsContent>

          <TabsContent value="notifications" className="space-y-4 animate-fade-in">
            <Card className="card-elevated p-6">
              <div className="flex items-center gap-3 mb-6 border-b pb-3">
                <Bell className="w-5 h-5 text-primary" />
                <h3 className="text-lg font-semibold">{t('settings.notifications.title')}</h3>
              </div>

              <div className="space-y-6">
                <div className="flex items-center justify-between">
                  <div>
                    <div className="font-medium">{t('settings.notifications.push')}</div>
                    <div className="text-sm text-muted-foreground">
                      {t('settings.notifications.pushDesc')}
                    </div>
                  </div>
                  <Switch
                    checked={settings.pushNotifications}
                    onCheckedChange={(checked) =>
                      setSettings({ ...settings, pushNotifications: checked })
                    }
                  />
                </div>

                <div className="flex items-center justify-between">
                  <div>
                    <div className="font-medium">{t('settings.notifications.email')}</div>
                    <div className="text-sm text-muted-foreground">
                      {t('settings.notifications.emailDesc')}
                    </div>
                  </div>
                  <Switch
                    checked={settings.emailNotifications}
                    onCheckedChange={(checked) =>
                      setSettings({ ...settings, emailNotifications: checked })
                    }
                  />
                </div>

                <div className="flex items-center justify-between">
                  <div>
                    <div className="font-medium">{t('settings.notifications.sms')}</div>
                    <div className="text-sm text-muted-foreground">
                      {t('settings.notifications.smsDesc')}
                    </div>
                  </div>
                  <Switch
                    checked={settings.smsNotifications}
                    onCheckedChange={(checked) =>
                      setSettings({ ...settings, smsNotifications: checked })
                    }
                  />
                </div>

                <div className="flex items-center justify-between">
                  <div>
                    <div className="font-medium">{t('settings.notifications.surveyReminders')}</div>
                    <div className="text-sm text-muted-foreground">
                      {t('settings.notifications.surveyRemindersDesc')}
                    </div>
                  </div>
                  <Switch
                    checked={settings.surveyReminders}
                    onCheckedChange={(checked) =>
                      setSettings({ ...settings, surveyReminders: checked })
                    }
                  />
                </div>
              </div>
            </Card>
          </TabsContent>

          <TabsContent value="security" className="space-y-4 animate-fade-in">
            <Card className="card-elevated p-6">
              <div className="flex items-center gap-3 mb-6 border-b pb-3">
                <Shield className="w-5 h-5 text-primary" />
                <h3 className="text-lg font-semibold">{t('settings.security.title')}</h3>
              </div>

              <div className="space-y-6">
                <div className="flex items-center justify-between">
                  <div>
                    <div className="font-medium">{t('settings.security.autoLogout')}</div>
                    <div className="text-sm text-muted-foreground">
                      {t('settings.security.autoLogoutDesc')}
                    </div>
                  </div>
                  <Switch
                    checked={settings.autoLogout}
                    onCheckedChange={(checked) =>
                      setSettings({ ...settings, autoLogout: checked })
                    }
                  />
                </div>

                {settings.autoLogout && (
                  <div>
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('settings.security.autoLogoutTime')}
                    </label>
                    <Select
                      value={settings.logoutTime}
                      onValueChange={(value) => setSettings({ ...settings, logoutTime: value })}
                    >
                      <SelectTrigger>
                        <SelectValue />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="15">{t('settings.security.15min')}</SelectItem>
                        <SelectItem value="30">{t('settings.security.30min')}</SelectItem>
                        <SelectItem value="60">{t('settings.security.1hour')}</SelectItem>
                        <SelectItem value="120">{t('settings.security.2hours')}</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>
                )}

                <div className="flex items-center justify-between">
                  <div>
                    <div className="font-medium">{t('settings.security.twoFactor')}</div>
                    <div className="text-sm text-muted-foreground">
                      {t('settings.security.twoFactorDesc')}
                    </div>
                  </div>
                  <Switch
                    checked={settings.twoFactorAuth}
                    onCheckedChange={(checked) =>
                      setSettings({ ...settings, twoFactorAuth: checked })
                    }
                  />
                </div>

                <div className="flex items-center justify-between">
                  <div>
                    <div className="font-medium">{t('settings.security.biometric')}</div>
                    <div className="text-sm text-muted-foreground">
                      {t('settings.security.biometricDesc')}
                    </div>
                  </div>
                  <Switch
                    checked={settings.biometricAuth}
                    onCheckedChange={(checked) =>
                      setSettings({ ...settings, biometricAuth: checked })
                    }
                  />
                </div>
              </div>
            </Card>
          </TabsContent>

          <TabsContent value="data" className="space-y-4 animate-fade-in">
            <Card className="card-elevated p-6">
              <div className="flex items-center gap-3 mb-6 border-b pb-3">
                <Database className="w-5 h-5 text-primary" />
                <h3 className="text-lg font-semibold">{t('settings.data.title')}</h3>
              </div>

              <div className="space-y-6">
                <div className="flex items-center justify-between">
                  <div>
                    <div className="font-medium">{t('settings.data.autoBackup')}</div>
                    <div className="text-sm text-muted-foreground">
                      {t('settings.data.autoBackupDesc')}
                    </div>
                  </div>
                  <Switch
                    checked={settings.autoBackup}
                    onCheckedChange={(checked) =>
                      setSettings({ ...settings, autoBackup: checked })
                    }
                  />
                </div>

                {settings.autoBackup && (
                  <div>
                    <label className="text-sm font-medium text-foreground mb-2 block">
                      {t('settings.data.backupFrequency')}
                    </label>
                    <Select
                      value={settings.backupFrequency}
                      onValueChange={(value) => setSettings({ ...settings, backupFrequency: value })}
                    >
                      <SelectTrigger>
                        <SelectValue />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="hourly">{t('settings.data.hourly')}</SelectItem>
                        <SelectItem value="daily">{t('settings.data.daily')}</SelectItem>
                        <SelectItem value="weekly">{t('settings.data.weekly')}</SelectItem>
                        <SelectItem value="monthly">{t('settings.data.monthly')}</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>
                )}

                <div>
                  <label className="text-sm font-medium text-foreground mb-2 block">
                    {t('settings.data.dataRetention')}
                  </label>
                  <Input
                    type="number"
                    value={settings.dataRetention}
                    onChange={(e) => setSettings({ ...settings, dataRetention: e.target.value })}
                    placeholder="365"
                  />
                </div>

                <div>
                  <label className="text-sm font-medium text-foreground mb-2 block">
                    {t('settings.data.exportFormat')}
                  </label>
                  <Select
                    value={settings.exportFormat}
                    onValueChange={(value) => setSettings({ ...settings, exportFormat: value })}
                  >
                    <SelectTrigger>
                      <SelectValue />
                    </SelectTrigger>
                    <SelectContent>
                      <SelectItem value="excel">{t('settings.data.excel')}</SelectItem>
                      <SelectItem value="csv">{t('settings.data.csv')}</SelectItem>
                      <SelectItem value="pdf">{t('settings.data.pdf')}</SelectItem>
                      <SelectItem value="json">{t('settings.data.json')}</SelectItem>
                    </SelectContent>
                  </Select>
                </div>

                <div className="pt-4 border-t border-border">
                  <Button variant="outline" className="w-full">
                    <RefreshCw className="w-4 h-4 mr-2" />
                    {t('settings.data.syncNow')}
                  </Button>
                </div>
              </div>
            </Card>
          </TabsContent>
        </Tabs>
      </div>
    </div>
  );
};

export default SettingsView;