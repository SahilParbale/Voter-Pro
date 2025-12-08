import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import {
  ArrowLeft, BarChart, PieChart, Users, Calendar,
  TrendingUp, Download
} from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';

interface StatisticsViewProps {
  onBack: () => void;
}

const StatisticsView = ({ onBack }: StatisticsViewProps) => {
  const { t } = useLanguage();
  const [activeTab, setActiveTab] = useState('age');
  const [ageData, setAgeData] = useState<any[]>([]);
  const [genderData, setGenderData] = useState<any[]>([]);
  const [totalVoters, setTotalVoters] = useState(0);
  const [totalBooths, setTotalBooths] = useState(0);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    const fetchStatistics = async () => {
      try {
        setLoading(true);

        // @ts-ignore
        const { data, error } = await supabase.rpc('get_voter_statistics');

        if (error) throw error;

        if (data) {
          const stats = data as any;
          setTotalVoters(stats.total_voters || 0);

          // Process age data
          const ageGroups = stats.age_groups || {};
          const totalAgeVoters = Object.values(ageGroups).reduce((sum: any, count: any) => sum + count, 0);
          setAgeData(Object.entries(ageGroups).map(([range, count]) => ({
            range,
            count: count as number,
            percentage: totalAgeVoters > 0 ? Math.round(((count as number) / (totalAgeVoters as number)) * 100) : 0
          })));

          // Process gender data
          const genderGroups = stats.gender_groups || {};
          const totalGenderVoters = Object.values(genderGroups).reduce((sum: any, count: any) => sum + count, 0);
          setGenderData(Object.entries(genderGroups).map(([gender, count]) => ({
            gender,
            count: count as number,
            percentage: totalGenderVoters > 0 ? Math.round(((count as number) / (totalGenderVoters as number)) * 100) : 0
          })));

          // Fetch unique part_no count for total booths
          const { data: boothsData, error: boothsError } = await supabase
            .from('voters')
            .select('part_no');

          if (!boothsError && boothsData) {
            const allPartNos = boothsData.map(v => v.part_no).filter(Boolean);
            const uniqueBooths = new Set(allPartNos);
            console.log('Total voters fetched:', boothsData.length);
            console.log('Non-null part_no count:', allPartNos.length);
            console.log('Unique part_no values:', Array.from(uniqueBooths));
            console.log('Unique booth count:', uniqueBooths.size);
            setTotalBooths(uniqueBooths.size);
          }
        }
      } catch (err) {
        console.error('Failed to fetch statistics:', err);
      } finally {
        setLoading(false);
      }
    };


    fetchStatistics();
  }, []);

  const getAgeColor = (index: number) => {
    const colors = ['#3b82f6', '#10b981', '#f59e0b', '#ef4444', '#8b5cf6'];
    return colors[index % colors.length];
  };

  return (
    <div className="min-h-screen bg-background">
      {/* Header */}
      <div className="bg-primary text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button
            variant="ghost"
            size="sm"
            onClick={onBack}
            className="text-primary-foreground hover:bg-white/10"
          >
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('statistics.title')}</h1>
          <div className="ml-auto">
            <Button
              variant="ghost"
              size="sm"
              className="text-primary-foreground hover:bg-white/10"
            >
              <Download className="w-4 h-4 mr-2" />
              {t('statistics.export')}
            </Button>
          </div>
        </div>
      </div>

      <div className="p-4">
        {/* Summary Cards */}
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
          <Card className="card-elevated p-4 text-center border-border">
            <div className="text-2xl font-bold text-primary">{totalVoters.toLocaleString()}</div>
            <div className="text-xs text-muted-foreground">{t('statistics.totalVoters')}</div>
          </Card>
          <Card className="card-elevated p-4 text-center border-border">
            <div className="text-2xl font-bold text-success">0</div>
            <div className="text-xs text-muted-foreground">{t('statistics.activeVoters')}</div>
          </Card>
          <Card className="card-elevated p-4 text-center border-border">
            <div className="text-2xl font-bold text-warning">{totalBooths}</div>
            <div className="text-xs text-muted-foreground">{t('statistics.totalBooths')}</div>
          </Card>
          <Card className="card-elevated p-4 text-center border-border">
            <div className="text-2xl font-bold text-accent">0</div>
            <div className="text-xs text-muted-foreground">{t('statistics.surveyed')}</div>
          </Card>
        </div>

        <Tabs value={activeTab} onValueChange={setActiveTab} className="space-y-4">
          <TabsList className="grid w-full grid-cols-3">
            <TabsTrigger value="age">{t('statistics.ageCount')}</TabsTrigger>
            <TabsTrigger value="gender">{t('statistics.genderCount')}</TabsTrigger>
            <TabsTrigger value="voter">{t('statistics.voterCounter')}</TabsTrigger>
          </TabsList>

          <TabsContent value="age" className="space-y-4">
            <Card className="card-elevated p-6 border-border">
              <div className="flex items-center justify-between mb-6">
                <h3 className="text-lg font-semibold">{t('statistics.ageDistribution')}</h3>
                <BarChart className="w-5 h-5 text-muted-foreground" />
              </div>

              {/* Age Chart Visualization */}
              <div className="space-y-4">
                {ageData.map((item, index) => (
                  <div key={item.range} className="space-y-2">
                    <div className="flex items-center justify-between text-sm">
                      <span className="font-medium">{item.range} {t('statistics.years')}</span>
                      <span className="text-muted-foreground">{item.count.toLocaleString()} ({item.percentage}%)</span>
                    </div>
                    <div className="w-full bg-muted rounded-full h-3">
                      <div
                        className="h-3 rounded-full transition-all duration-500"
                        style={{
                          width: `${item.percentage}%`,
                          backgroundColor: getAgeColor(index)
                        }}
                      />
                    </div>
                  </div>
                ))}
              </div>

              {/* Pie Chart Representation */}
              <div className="mt-8 flex justify-center">
                <div className="relative w-48 h-48">
                  <svg className="w-48 h-48 transform -rotate-90">
                    {ageData.reduce((acc, item, index) => {
                      const prevTotal = ageData.slice(0, index).reduce((sum, prev) => sum + prev.percentage, 0);
                      const strokeDasharray = `${item.percentage * 2.51} ${251.2 - item.percentage * 2.51}`;
                      const strokeDashoffset = -prevTotal * 2.51;

                      acc.push(
                        <circle
                          key={item.range}
                          cx="96"
                          cy="96"
                          r="40"
                          fill="transparent"
                          stroke={getAgeColor(index)}
                          strokeWidth="16"
                          strokeDasharray={strokeDasharray}
                          strokeDashoffset={strokeDashoffset}
                          className="transition-all duration-500"
                        />
                      );
                      return acc;
                    }, [] as JSX.Element[])}
                  </svg>
                  <div className="absolute inset-0 flex items-center justify-center">
                    <div className="text-center">
                      <div className="text-lg font-bold">{totalVoters.toLocaleString()}</div>
                      <div className="text-xs text-muted-foreground">{t('statistics.total')}</div>
                    </div>
                  </div>
                </div>
              </div>

              {/* Legend */}
              <div className="mt-4 grid grid-cols-2 md:grid-cols-5 gap-2">
                {ageData.map((item, index) => (
                  <div key={item.range} className="flex items-center gap-2">
                    <div
                      className="w-3 h-3 rounded-full"
                      style={{ backgroundColor: getAgeColor(index) }}
                    />
                    <span className="text-xs text-muted-foreground">{item.range}</span>
                  </div>
                ))}
              </div>
            </Card>
          </TabsContent>

          <TabsContent value="gender" className="space-y-4">
            <Card className="card-elevated p-6 border-border">
              <div className="flex items-center justify-between mb-6">
                <h3 className="text-lg font-semibold">{t('statistics.genderDistribution')}</h3>
                <PieChart className="w-5 h-5 text-muted-foreground" />
              </div>

              {/* Gender Stats */}
              <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                <div className="space-y-4">
                  {genderData.map((item, index) => (
                    <div key={item.gender} className="space-y-2">
                      <div className="flex items-center justify-between text-sm">
                        <span className="font-medium">{item.gender}</span>
                        <span className="text-muted-foreground">{item.count.toLocaleString()} ({item.percentage}%)</span>
                      </div>
                      <div className="w-full bg-muted rounded-full h-4">
                        <div
                          className="h-4 rounded-full transition-all duration-500"
                          style={{
                            width: `${item.percentage}%`,
                            backgroundColor: index === 0 ? '#3b82f6' : '#f472b6'
                          }}
                        />
                      </div>
                    </div>
                  ))}
                </div>

                {/* Gender Pie Chart */}
                {genderData.length >= 2 && (
                  <div className="flex justify-center">
                    <div className="relative w-32 h-32">
                      <svg className="w-32 h-32 transform -rotate-90">
                        <circle
                          cx="64"
                          cy="64"
                          r="30"
                          fill="transparent"
                          stroke="#3b82f6"
                          strokeWidth="12"
                          strokeDasharray={`${genderData[0].percentage * 1.88} ${188 - genderData[0].percentage * 1.88}`}
                          className="transition-all duration-500"
                        />
                        <circle
                          cx="64"
                          cy="64"
                          r="30"
                          fill="transparent"
                          stroke="#f472b6"
                          strokeWidth="12"
                          strokeDasharray={`${genderData[1].percentage * 1.88} ${188 - genderData[1].percentage * 1.88}`}
                          strokeDashoffset={-genderData[0].percentage * 1.88}
                          className="transition-all duration-500"
                        />
                      </svg>
                      <div className="absolute inset-0 flex items-center justify-center">
                        <div className="text-center">
                          <div className="text-sm font-bold">{totalVoters.toLocaleString()}</div>
                        </div>
                      </div>
                    </div>
                  </div>
                )}
              </div>

              {/* Gender Legend */}
              <div className="mt-4 flex justify-center gap-6">
                <div className="flex items-center gap-2">
                  <div className="w-3 h-3 rounded-full bg-primary" />
                  <span className="text-sm">{t('statistics.male')}</span>
                </div>
                <div className="flex items-center gap-2">
                  <div className="w-3 h-3 rounded-full bg-primary/60" />
                  <span className="text-sm">{t('statistics.female')}</span>
                </div>
              </div>
            </Card>
          </TabsContent>

          <TabsContent value="voter" className="space-y-4">
            <Card className="card-elevated p-6 border-border">
              <div className="flex items-center justify-between mb-6">
                <h3 className="text-lg font-semibold">{t('statistics.voterCounter')}</h3>
                <Users className="w-5 h-5 text-muted-foreground" />
              </div>

              <div className="text-center py-12">
                <TrendingUp className="w-16 h-16 text-muted-foreground mx-auto mb-4" />
                <h3 className="text-lg font-semibold text-foreground mb-2">{t('statistics.comingSoon')}</h3>
                <p className="text-muted-foreground">{t('statistics.advancedAnalytics')}</p>
              </div>
            </Card>
          </TabsContent>
        </Tabs>
      </div>
    </div>
  );
};

export default StatisticsView;