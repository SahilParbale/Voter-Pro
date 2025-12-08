import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Users, CheckCircle, Clock, BarChart3, RefreshCw } from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { supabase } from "@/integrations/supabase/client";
import { Progress } from "@/components/ui/progress";
import { toast } from '@/hooks/use-toast';

interface VoteCompletionStatsViewProps {
    onBack: () => void;
    onSelect: (route: string) => void;
}

interface StatCategory {
    id: string;
    label: string;
    total: number;
    completed: number;
    pending: number;
    color: string;
    route: string;
}

const VoteCompletionStatsView = ({ onBack, onSelect }: VoteCompletionStatsViewProps) => {
    const { t } = useLanguage();
    const [loading, setLoading] = useState(true);
    const [stats, setStats] = useState<StatCategory[]>([
        { id: 'family', label: t('voteStats.familyVoting'), total: 0, completed: 0, pending: 0, color: 'text-blue-600', route: 'family-voting-list' },
        { id: 'duplicate', label: t('voteStats.duplicateVoters'), total: 0, completed: 0, pending: 0, color: 'text-red-600', route: 'duplicate-voters-list' },
        { id: 'special', label: t('voteStats.specialVoters'), total: 0, completed: 0, pending: 0, color: 'text-purple-600', route: 'special-voters-list' },
        { id: 'party_worker', label: t('voteStats.partyWorkerVoters'), total: 0, completed: 0, pending: 0, color: 'text-indigo-600', route: 'party-worker-list' },
    ]);

    const fetchStats = async () => {
        try {
            setLoading(true);
            const { data, error } = await (supabase.rpc as any)('get_vote_completion_stats');

            if (error) throw error;

            if (data) {
                setStats([
                    {
                        id: 'family',
                        label: t('voteStats.familyVoting'),
                        total: data.family.total,
                        completed: data.family.completed,
                        pending: data.family.total - data.family.completed,
                        color: 'text-blue-600',
                        route: 'family-voting-list'
                    },
                    {
                        id: 'duplicate',
                        label: t('voteStats.duplicateVoters'),
                        total: data.duplicate.total,
                        completed: data.duplicate.completed,
                        pending: data.duplicate.total - data.duplicate.completed,
                        color: 'text-red-600',
                        route: 'duplicate-voters-list'
                    },
                    {
                        id: 'special',
                        label: t('voteStats.specialVoters'),
                        total: data.special.total,
                        completed: data.special.completed,
                        pending: data.special.total - data.special.completed,
                        color: 'text-purple-600',
                        route: 'special-voters-list'
                    },
                    {
                        id: 'party_worker',
                        label: t('voteStats.partyWorkerVoters'),
                        total: data.party_worker.total,
                        completed: data.party_worker.completed,
                        pending: data.party_worker.total - data.party_worker.completed,
                        color: 'text-indigo-600',
                        route: 'party-worker-list'
                    },
                ]);
            }
        } catch (err: any) {
            console.error('Error fetching stats:', err);
            toast({
                title: t('common.error'),
                description: err.message || err.error_description || t('voteStats.errorLoad'),
                variant: "destructive"
            });
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        fetchStats();
    }, []);

    return (
        <div className="min-h-screen bg-gradient-to-br from-background via-secondary/30 to-background">
            <div className="app-header safe-area-inset-top">
                <div className="p-3">
                    <div className="flex items-center justify-between">
                        <div className="flex items-center gap-3">
                            <Button variant="ghost" size="sm" onClick={onBack} className="text-white hover:bg-white/10">
                                <ArrowLeft className="w-5 h-5" />
                            </Button>
                            <h1 className="text-lg font-bold text-white">{t('voteStats.title')}</h1>
                        </div>
                        <Button
                            variant="glass"
                            size="icon-sm"
                            onClick={fetchStats}
                            disabled={loading}
                        >
                            <RefreshCw className={`w-4 h-4 ${loading ? 'animate-spin' : ''}`} />
                        </Button>
                    </div>
                </div>
            </div>

            <div className="p-4 space-y-6 max-w-5xl mx-auto custom-scrollbar pb-24">
                {loading && stats.every(s => s.total === 0) ? (
                    <div className="text-center py-20">
                        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-primary mx-auto mb-4"></div>
                        <p className="text-muted-foreground">{t('voteStats.loadingStats')}</p>
                    </div>
                ) : (
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                        {stats.map((stat, index) => {
                            const percentage = stat.total > 0 ? Math.round((stat.completed / stat.total) * 100) : 0;

                            return (
                                <Card
                                    key={stat.id}
                                    className="card-interactive group overflow-hidden cursor-pointer hover:shadow-xl transition-all duration-300 border-2 border-transparent hover:border-primary/20"
                                    style={{ animationDelay: `${index * 100}ms` }}
                                    onClick={() => onSelect(stat.route)}
                                >
                                    <div className="p-6">
                                        <div className="flex items-center justify-between mb-4">
                                            <div className={`flex items-center gap-3 ${stat.color}`}>
                                                <div className="p-2 bg-current/10 rounded-lg">
                                                    <BarChart3 className="w-6 h-6" />
                                                </div>
                                                <h3 className="text-lg font-bold text-foreground">{stat.label}</h3>
                                            </div>
                                            <div className="text-3xl font-black text-foreground">{percentage}%</div>
                                        </div>

                                        <Progress value={percentage} className="h-3 mb-6 bg-secondary" />

                                        <div className="grid grid-cols-2 gap-4">
                                            <div className="bg-green-50/80 dark:bg-green-900/20 p-4 rounded-xl border border-green-100 dark:border-green-900/50 transition-colors group-hover:bg-green-50 dark:group-hover:bg-green-900/30">
                                                <div className="flex items-center gap-2 text-green-700 dark:text-green-400 mb-1">
                                                    <CheckCircle className="w-4 h-4" />
                                                    <span className="text-sm font-semibold">{t('voteStats.completed')}</span>
                                                </div>
                                                <div className="text-2xl font-bold text-green-800 dark:text-green-300">{stat.completed}</div>
                                            </div>

                                            <div className="bg-orange-50/80 dark:bg-orange-900/20 p-4 rounded-xl border border-orange-100 dark:border-orange-900/50 transition-colors group-hover:bg-orange-50 dark:group-hover:bg-orange-900/30">
                                                <div className="flex items-center gap-2 text-orange-700 dark:text-orange-400 mb-1">
                                                    <Clock className="w-4 h-4" />
                                                    <span className="text-sm font-semibold">{t('voteStats.pending')}</span>
                                                </div>
                                                <div className="text-2xl font-bold text-orange-800 dark:text-orange-300">{stat.pending}</div>
                                            </div>
                                        </div>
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

export default VoteCompletionStatsView;
