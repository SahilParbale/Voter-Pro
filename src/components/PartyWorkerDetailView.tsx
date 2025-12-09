
import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { ArrowLeft, UserPlus, Trash2, Phone, User, CheckCircle, Clock } from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { supabase } from '@/integrations/supabase/client';
import { useToast } from '@/hooks/use-toast';
import { PartyWorker } from './PartyWorkerListView';
import {
    Select,
    SelectContent,
    SelectItem,
    SelectTrigger,
    SelectValue,
} from "@/components/ui/select";

interface PartyWorkerDetailViewProps {
    worker: PartyWorker;
    onBack: () => void;
    onAddVoter: () => void;
}

interface AssignedVoter {
    id: string;
    applicant_full_name: string;
    slnoinpart: string;
    part_no: string;
    age: number;
    gender: string;
    v_address: string;
    mobile_number?: string;
    party_worker: string;
    favor_status?: string;
    ac_no?: string;
}

const PartyWorkerDetailView = ({ worker, onBack, onAddVoter }: PartyWorkerDetailViewProps) => {
    const { t } = useLanguage();
    const { toast } = useToast();
    const [loading, setLoading] = useState(true);
    const [voters, setVoters] = useState<AssignedVoter[]>([]);
    const [filterStatus, setFilterStatus] = useState<string>('all');
    const [acFilter, setAcFilter] = useState<string>('all');
    const [partFilter, setPartFilter] = useState<string>('all');

    const uniqueACs = Array.from(new Set(voters.map(v => v.ac_no).filter(Boolean))).sort((a, b) => {
        return parseInt(a as string) - parseInt(b as string);
    });

    const uniqueParts = Array.from(new Set(voters.map(v => v.part_no).filter(Boolean))).sort((a, b) => {
        return parseInt(a as string) - parseInt(b as string);
    });

    useEffect(() => {
        fetchAssignedVoters();
    }, [worker.name]);

    const getVotingStatus = (voter: AssignedVoter) => {
        if (voter.favor_status === 'voted') {
            return { status: 'completed', label: 'Completed', icon: CheckCircle, color: 'text-green-600' };
        } else {
            return { status: 'pending', label: 'Pending', icon: Clock, color: 'text-orange-600' };
        }
    };

    const fetchAssignedVoters = async () => {
        try {
            const { data, error } = await supabase
                .from('voters')
                .select('*')
                .eq('party_worker', worker.name)
                .order('applicant_full_name');

            if (error) throw error;

            setVoters((data as unknown as AssignedVoter[]) || []);
        } catch (error) {
            console.error('Error fetching assigned voters:', error);
            toast({
                title: "Error",
                description: "Failed to load assigned voters",
                variant: "destructive"
            });
        } finally {
            setLoading(false);
        }
    };

    const handleRemoveVoter = async (voterId: string) => {
        try {
            const { error } = await supabase
                .from('voters')
                .update({ party_worker: null } as any)
                .eq('id', voterId);

            if (error) throw error;

            setVoters(prev => prev.filter(v => v.id !== voterId));

            toast({
                title: "Success",
                description: "Voter removed from worker",
            });
        } catch (error) {
            console.error('Error removing voter:', error);
            toast({
                title: "Error",
                description: "Failed to remove voter",
                variant: "destructive"
            });
        }
    };

    return (
        <div className="min-h-screen bg-background pb-20">
            {/* Header */}
            <div className="bg-primary text-white p-4 sticky top-0 z-10 shadow-md">
                <div className="flex items-center justify-between">
                    <div className="flex items-center gap-3">
                        <Button
                            variant="ghost"
                            size="sm"
                            onClick={onBack}
                            className="text-white hover:bg-white/10"
                        >
                            <ArrowLeft className="w-5 h-5" />
                        </Button>
                        <div>
                            <h1 className="text-lg font-semibold">{worker.name}</h1>
                            <div className="flex items-center gap-1 text-xs opacity-90">
                                <Phone className="w-3 h-3" />
                                <span>{worker.mobile}</span>
                            </div>
                        </div>
                    </div>
                    <div className="flex items-center gap-2">
                        <Select value={acFilter} onValueChange={setAcFilter}>
                            <SelectTrigger className="w-[120px] h-9 bg-white text-primary border-none text-xs">
                                <SelectValue placeholder={t('placeholder.allACNumbers')} />
                            </SelectTrigger>
                            <SelectContent>
                                <SelectItem value="all">{t('placeholder.allACNumbers')}</SelectItem>
                                {uniqueACs.map(ac => (
                                    <SelectItem key={ac} value={ac as string}>AC {ac}</SelectItem>
                                ))}
                            </SelectContent>
                        </Select>

                        <Select value={partFilter} onValueChange={setPartFilter}>
                            <SelectTrigger className="w-[120px] h-9 bg-white text-primary border-none text-xs">
                                <SelectValue placeholder={t('placeholder.allParts')} />
                            </SelectTrigger>
                            <SelectContent>
                                <SelectItem value="all">{t('placeholder.allParts')}</SelectItem>
                                {uniqueParts.map(part => (
                                    <SelectItem key={part} value={part as string}>{t('specialVoters.part')} {part}</SelectItem>
                                ))}
                            </SelectContent>
                        </Select>

                        <Select value={filterStatus} onValueChange={setFilterStatus}>
                            <SelectTrigger className="w-[120px] h-9 bg-white text-primary border-none text-xs">
                                <SelectValue />
                            </SelectTrigger>
                            <SelectContent>
                                <SelectItem value="all">{t('placeholder.allStatus')}</SelectItem>
                                <SelectItem value="pending">{t('specialVoters.votingPending')}</SelectItem>
                                <SelectItem value="completed">{t('specialVoters.votingCompleted')}</SelectItem>
                            </SelectContent>
                        </Select>

                        <Button
                            variant="secondary"
                            size="sm"
                            className="bg-white text-primary hover:bg-gray-100 flex items-center gap-2"
                            onClick={onAddVoter}
                        >
                            <UserPlus className="w-4 h-4" />
                            <span className="hidden sm:inline">Add Voter</span>
                        </Button>
                    </div>
                </div>
            </div>

            <div className="p-4 space-y-4">
                <div className="bg-blue-50 p-3 rounded-lg border border-blue-100 text-blue-800 text-sm flex justify-between items-center">
                    <span className="font-medium">Assigned Voters</span>
                    <span className="bg-white px-2 py-0.5 rounded-full text-xs font-bold shadow-sm">
                        {voters.length}
                    </span>
                </div>

                {loading ? (
                    <div className="text-center py-10">Loading...</div>
                ) : voters.length === 0 ? (
                    <div className="flex flex-col items-center justify-center py-10 text-gray-500 gap-2">
                        <User className="w-10 h-10 text-gray-300" />
                        <p>No voters assigned to this worker.</p>
                        <p className="text-sm">Click "Add Voter" to assign someone.</p>
                    </div>
                ) : (
                    (() => {
                        const filteredVoters = voters.filter(voter => {
                            if (filterStatus !== 'all') {
                                const { status } = getVotingStatus(voter);
                                if (status !== filterStatus) return false;
                            }
                            if (acFilter !== 'all' && voter.ac_no !== acFilter) return false;
                            if (partFilter !== 'all' && voter.part_no !== partFilter) return false;
                            return true;
                        });

                        if (filteredVoters.length === 0) {
                            return (
                                <div className="flex flex-col items-center justify-center py-10 text-gray-500 gap-2">
                                    <User className="w-10 h-10 text-gray-300" />
                                    <p>{t('specialVoters.noMatchingVoters')}</p>
                                </div>
                            );
                        }

                        return filteredVoters.map((voter) => (
                            <Card key={voter.id} className="p-4 border-l-4 border-l-primary shadow-sm">
                                <div className="flex justify-between items-start">
                                    <div className="flex-1">
                                        <h3 className="font-bold text-lg text-gray-800">{voter.applicant_full_name}</h3>
                                        <div className="flex flex-wrap gap-2 mt-2">
                                            <span className="inline-block px-2 py-0.5 bg-gray-100 text-gray-700 text-xs rounded-full font-medium">
                                                Serial: {voter.slnoinpart}
                                            </span>
                                            <span className="inline-block px-2 py-0.5 bg-gray-100 text-gray-700 text-xs rounded-full font-medium">
                                                Part: {voter.part_no}
                                            </span>
                                        </div>
                                        <p className="text-sm text-gray-600 mt-2">{voter.v_address}</p>
                                        <div className="flex gap-3 text-xs text-gray-500 mt-1">
                                            <span>Age: {voter.age}</span>
                                            <span>•</span>
                                            <span>Gender: {voter.gender}</span>
                                            {voter.mobile_number && (
                                                <>
                                                    <span>•</span>
                                                    <span className="flex items-center gap-1">
                                                        <Phone className="w-3 h-3" />
                                                        {voter.mobile_number}
                                                    </span>
                                                </>
                                            )}
                                        </div>
                                        <div className="mt-2 flex items-center gap-2">
                                            {(() => {
                                                const status = getVotingStatus(voter);
                                                const StatusIcon = status.icon;
                                                return (
                                                    <div className={`flex items-center gap-1 text-xs font-medium ${status.color}`}>
                                                        <StatusIcon className="w-3 h-3" />
                                                        Voting: {status.label}
                                                    </div>
                                                );
                                            })()}
                                        </div>
                                    </div>
                                    <Button
                                        variant="ghost"
                                        size="icon"
                                        className="text-red-500 hover:text-red-700 hover:bg-red-50"
                                        onClick={() => handleRemoveVoter(voter.id)}
                                    >
                                        <Trash2 className="w-5 h-5" />
                                    </Button>
                                </div>
                            </Card>
                        ));
                    })()
                )}
            </div>
        </div>
    );
};

export default PartyWorkerDetailView;
