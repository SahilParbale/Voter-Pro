
import { useState, useEffect, useRef } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Phone, CheckCircle2, AlertCircle, UserPlus } from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { supabase } from '@/integrations/supabase/client';
import { useToast } from '@/hooks/use-toast';
import {
    Select,
    SelectContent,
    SelectItem,
    SelectTrigger,
    SelectValue,
} from "@/components/ui/select";

interface DuplicateVotersViewProps {
    onBack: () => void;
    onViewVotingComplete: () => void;
}

interface Voter {
    id: string;
    applicant_full_name: string;
    relation_full_name: string;
    slnoinpart: string;
    part_no: string;
    age: number;
    gender: string;
    v_address: string;
    has_voted: boolean;
    favor_status?: string;
    party_worker?: string;
    party_worker_mobile?: string;
    mobile_number?: string;
}

const DuplicateVotersView = ({ onBack, onViewVotingComplete }: DuplicateVotersViewProps) => {
    const { t } = useLanguage();
    const { toast } = useToast();
    const [loading, setLoading] = useState(true);
    const [duplicateGroups, setDuplicateGroups] = useState<Record<string, Voter[]>>({});
    const [partyWorkers, setPartyWorkers] = useState<Record<string, string>>({});

    // Lazy loading state
    const [visibleCount, setVisibleCount] = useState(20);
    const observerTarget = useRef(null);

    useEffect(() => {
        const init = async () => {
            await Promise.all([fetchDuplicateVoters(), fetchPartyWorkers()]);
        };
        init();
    }, []);

    // Intersection Observer for lazy loading
    useEffect(() => {
        const observer = new IntersectionObserver(
            entries => {
                if (entries[0].isIntersecting) {
                    setVisibleCount(prev => prev + 20);
                }
            },
            { threshold: 0.1 }
        );

        if (observerTarget.current) {
            observer.observe(observerTarget.current);
        }

        return () => {
            if (observerTarget.current) {
                observer.unobserve(observerTarget.current);
            }
        };
    }, [observerTarget.current]); // Depend on ref current change (though usually stable) or better, just run once and handle re-observation if needed but simple ref dependency is tricky in effect.
    // Actually, safer to rely on the element existing. The element exists when data is loaded.
    // Let's attach observer when duplicateGroups changes or just keep it active.

    // Better effect dependency:
    useEffect(() => {
        const currentTarget = observerTarget.current;
        if (!currentTarget) return;

        const observer = new IntersectionObserver(
            entries => {
                if (entries[0].isIntersecting) {
                    setVisibleCount(prev => prev + 20);
                }
            },
            { threshold: 0.1 }
        );

        observer.observe(currentTarget);

        return () => {
            if (currentTarget) observer.unobserve(currentTarget);
        };
    }, [loading, duplicateGroups]); // Re-attach when data loads so ref is available

    const fetchPartyWorkers = async () => {
        const { data, error } = await (supabase.from('party_workers') as any).select('name, mobile');
        if (!error && data) {
            console.log('Fetched party workers:', data);
            const map: Record<string, string> = {};
            data.forEach((w: any) => {
                if (w.name && w.mobile) map[w.name] = w.mobile;
            });
            setPartyWorkers(map);
        }
    };

    const fetchDuplicateVoters = async () => {
        try {
            const { data, error } = await (supabase.rpc as any)('get_duplicate_voters');

            if (error) throw error;

            // Group by name + relation name
            const groups: Record<string, Voter[]> = {};
            (data as Voter[]).forEach(voter => {
                const key = `${voter.applicant_full_name} -${voter.relation_full_name} `;
                if (!groups[key]) groups[key] = [];
                groups[key].push(voter);
            });

            setDuplicateGroups(groups);
        } catch (error) {
            console.error('Error fetching duplicates:', error);
            toast({
                title: t('common.error'),
                description: t('duplicateVoters.errorLoadDuplicates'),
                variant: "destructive"
            });
        } finally {
            setLoading(false);
        }
    };

    const handleAssignWorker = async (voterId: string, workerName: string, groupKey: string) => {
        try {
            const { error } = await supabase
                .from('voters')
                .update({ party_worker: workerName })
                .eq('id', voterId);

            if (error) throw error;

            // Update local state
            setDuplicateGroups(prev => {
                const newGroups = { ...prev };
                newGroups[groupKey] = newGroups[groupKey].map(v =>
                    v.id === voterId ? { ...v, party_worker: workerName } : v
                );
                return newGroups;
            });

            toast({
                title: t('duplicateVoters.workerAssigned'),
                description: t('duplicateVoters.workerAssignedDesc').replace('{worker}', workerName),
            });
        } catch (error) {
            console.error('Error assigning worker:', error);
            toast({
                title: t('common.error'),
                description: t('duplicateVoters.errorAssignWorker'),
                variant: "destructive"
            });
        }
    };

    const handleMarkVoted = async (voter: Voter, groupKey: string) => {
        try {
            // 1. Mark this specific voter as voted
            const { error: updateError } = await supabase
                .from('voters')
                .update({
                    has_voted: true,
                    favor_status: 'voted'
                })
                .eq('id', voter.id);

            if (updateError) throw updateError;

            // 2. Send SMS if party worker mobile exists
            // Look up mobile from partyWorkers map if not directly on voter
            console.log('Processing voter for SMS:', voter);
            console.log('Available party workers:', partyWorkers);

            const workerMobile = voter.party_worker_mobile || (voter.party_worker ? partyWorkers[voter.party_worker] : undefined);

            if (workerMobile) {
                // Ensure number is in E.164 format (assume India +91 if missing)
                const formattedMobile = workerMobile.startsWith('+') ? workerMobile : `+91${workerMobile.replace(/\D/g, '')}`;

                console.log('Sending SMS to:', formattedMobile);

                const { error: smsError } = await supabase.functions.invoke('send-sms', {
                    body: {
                        to: formattedMobile,
                        message: `${voter.applicant_full_name} (Serial No: ${voter.slnoinpart}) has voted.`
                    }
                });

                if (smsError) {
                    console.error("Failed to send SMS:", smsError);
                    toast({
                        title: t('common.warning'),
                        description: t('duplicateVoters.votedMarkedSmsError'),
                        variant: "destructive"
                    });
                } else {
                    toast({
                        title: t('duplicateVoters.smsSent'),
                        description: t('duplicateVoters.smsSentDesc'),
                    });
                }
            } else {
                console.log("No mobile found for worker:", voter.party_worker);
                toast({
                    title: t('common.warning'),
                    description: t('duplicateVoters.votedMarkedNoSms'),
                    variant: "destructive"
                });
            }

            // 3. Update local state
            setDuplicateGroups(prev => {
                const newGroups = { ...prev };
                newGroups[groupKey] = newGroups[groupKey].map(v =>
                    v.id === voter.id ? { ...v, has_voted: true, favor_status: 'voted' } : v
                );
                return newGroups;
            });

            toast({
                title: t('common.success'),
                description: t('duplicateVoters.successVoted'),
            });

        } catch (error) {
            console.error('Error marking voted:', error);
            toast({
                title: t('common.error'),
                description: t('duplicateVoters.errorMarkVoted'),
                variant: "destructive"
            });
        }
    };

    const allGroups = Object.entries(duplicateGroups);
    const visibleGroups = allGroups.slice(0, visibleCount);

    return (
        <div className="min-h-screen bg-background pb-20">
            {/* Header */}
            <div className="bg-primary text-white p-4 sticky top-0 z-10 shadow-md">
                <div className="flex items-center gap-3">
                    <Button
                        variant="ghost"
                        size="sm"
                        onClick={onBack}
                        className="text-white hover:bg-white/10"
                    >
                        <ArrowLeft className="w-5 h-5" />
                    </Button>
                    <h1 className="text-lg font-semibold">{t('duplicateVoters.title')}</h1>
                </div>
                <Button
                    variant="secondary"
                    size="sm"
                    className="bg-white text-primary hover:bg-gray-100"
                    onClick={onViewVotingComplete}
                >
                    {t('duplicateVoters.viewVotingComplete')}
                </Button>
            </div>

            <div className="p-4 space-y-6">
                {loading ? (
                    <div className="text-center py-10">{t('duplicateVoters.loading')}</div>
                ) : allGroups.length === 0 ? (
                    <div className="text-center py-10 text-gray-500">{t('duplicateVoters.noDuplicates')}</div>
                ) : (
                    <>
                        {visibleGroups.map(([key, voters]) => (
                            <Card key={key} className="p-4 border-l-4 border-l-primary shadow-sm">
                                <div className="mb-3 pb-2 border-b">
                                    <h3 className="font-bold text-lg text-gray-800">{voters[0].applicant_full_name}</h3>
                                    <p className="text-sm text-gray-600">{t('voter.relation')} {voters[0].relation_full_name}</p>
                                </div>

                                <div className="space-y-3">
                                    {voters.map((voter) => (
                                        <div key={voter.id} className={`p-3 rounded-lg border ${voter.has_voted ? 'bg-green-50 border-green-200' : 'bg-gray-50 border-gray-200'}`}>
                                            <div className="flex justify-between items-start mb-2">
                                                <div className="flex-1">
                                                    <span className="inline-block px-2 py-0.5 bg-gray-200 text-gray-700 text-xs rounded-full font-medium mb-1">
                                                        {t('duplicateVoters.serial')}: {voter.slnoinpart}
                                                    </span>
                                                    <p className="text-sm text-gray-700">{voter.v_address}</p>
                                                    <div className="flex gap-2 text-xs text-gray-500 mt-1">
                                                        <span>{t('duplicateVoters.age')}: {voter.age}</span>
                                                        <span>•</span>
                                                        <span>{t('duplicateVoters.gender')}: {voter.gender}</span>
                                                    </div>

                                                    {/* Party Worker Assignment */}
                                                    <div className="mt-2">
                                                        {(voter.party_worker_mobile || (voter.party_worker && partyWorkers[voter.party_worker])) ? (
                                                            <div className="flex items-center gap-1 text-xs text-blue-600">
                                                                <Phone className="w-3 h-3" />
                                                                <span>{t('duplicateVoters.worker')}: {voter.party_worker} ({voter.party_worker_mobile || partyWorkers[voter.party_worker!]})</span>
                                                            </div>
                                                        ) : (
                                                            <div className="flex items-center gap-2 mt-1">
                                                                <span className="text-xs text-red-500 flex items-center gap-1">
                                                                    <AlertCircle className="w-3 h-3" />
                                                                    {t('duplicateVoters.noWorker')}
                                                                </span>
                                                                <Select onValueChange={(value) => handleAssignWorker(voter.id, value, key)}>
                                                                    <SelectTrigger className="h-7 text-xs w-[140px]">
                                                                        <SelectValue placeholder={t('duplicateVoters.assignWorker')} />
                                                                    </SelectTrigger>
                                                                    <SelectContent>
                                                                        {Object.keys(partyWorkers).map(name => (
                                                                            <SelectItem key={name} value={name}>{name}</SelectItem>
                                                                        ))}
                                                                    </SelectContent>
                                                                </Select>
                                                            </div>
                                                        )}
                                                    </div>
                                                </div>
                                                {voter.has_voted ? (
                                                    <div className="flex items-center text-green-600 gap-1 ml-2">
                                                        <CheckCircle2 className="w-5 h-5" />
                                                        <span className="text-xs font-bold">{t('duplicateVoters.voted')}</span>
                                                    </div>
                                                ) : (
                                                    <Button
                                                        size="sm"
                                                        className="bg-primary hover:bg-primary-dark text-white h-8 ml-2"
                                                        onClick={() => handleMarkVoted(voter, key)}
                                                    >
                                                        {t('duplicateVoters.markVoted')}
                                                    </Button>
                                                )}
                                            </div>
                                        </div>
                                    ))}
                                </div>

                                <div className="mt-3 bg-yellow-50 p-2 rounded text-xs text-yellow-800 flex items-start gap-2">
                                    <AlertCircle className="w-4 h-4 flex-shrink-0 mt-0.5" />
                                    <p>{t('duplicateVoters.warningMessage')}</p>
                                </div>
                            </Card>
                        ))}
                        {/* Sentinel for infinite scrolling */}
                        {visibleCount < allGroups.length && (
                            <div ref={observerTarget} className="h-10 flex items-center justify-center p-4">
                                <span className="text-sm text-gray-500">{t('common.loading')}...</span>
                            </div>
                        )}
                    </>
                )}
            </div>
        </div>
    );
};

export default DuplicateVotersView;
