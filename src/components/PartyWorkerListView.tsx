
import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { ArrowLeft, Plus, Trash2, Phone, User, ChevronRight } from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { supabase } from '@/integrations/supabase/client';
import { useToast } from '@/hooks/use-toast';
import {
    Dialog,
    DialogContent,
    DialogHeader,
    DialogTitle,
    DialogTrigger,
    DialogFooter,
    DialogClose
} from "@/components/ui/dialog";

interface PartyWorkerListViewProps {
    onBack: () => void;
    onSelectWorker: (worker: PartyWorker) => void;
}

export interface PartyWorker {
    id: string;
    name: string;
    mobile: string;
    allocation_area?: string;
    stats?: {
        total: number;
        completed: number;
        pending: number;
    };
}

const PartyWorkerListView = ({ onBack, onSelectWorker }: PartyWorkerListViewProps) => {
    const { t } = useLanguage();
    const { toast } = useToast();
    const [loading, setLoading] = useState(true);
    const [workers, setWorkers] = useState<PartyWorker[]>([]);
    const [isAddOpen, setIsAddOpen] = useState(false);

    // Form state
    const [newName, setNewName] = useState('');
    const [newMobile, setNewMobile] = useState('');

    useEffect(() => {
        fetchWorkers();
    }, []);

    const fetchWorkers = async () => {
        try {
            const { data: workersData, error } = await supabase
                .from('party_workers' as any)
                .select('*')
                .order('name');

            if (error) throw error;

            const workersList = (workersData as any) || [];

            // Fetch stats for each worker
            const workersWithStats = await Promise.all(workersList.map(async (worker: PartyWorker) => {
                const { data: voters, error: votersError } = await supabase
                    .from('voters')
                    .select('favor_status')
                    .eq('party_worker', worker.name);

                if (votersError) {
                    console.error(`Error fetching voters for ${worker.name}:`, votersError);
                    return { ...worker, stats: { total: 0, completed: 0, pending: 0 } };
                }

                const total = voters?.length || 0;
                const completed = voters?.filter((v: any) => v.favor_status === 'voted').length || 0;
                const pending = total - completed;

                return {
                    ...worker,
                    stats: { total, completed, pending }
                };
            }));

            setWorkers(workersWithStats);
        } catch (error) {
            console.error('Error fetching workers:', error);
            toast({
                title: t('common.error'),
                description: t('partyWorkers.errorLoad'),
                variant: "destructive"
            });
        } finally {
            setLoading(false);
        }
    };

    const handleAddWorker = async () => {
        if (!newName || !newMobile) {
            toast({
                title: t('common.error'),
                description: t('partyWorkers.validationError'),
                variant: "destructive"
            });
            return;
        }

        try {
            const { error } = await supabase
                .from('party_workers' as any)
                .insert([{ name: newName, mobile: newMobile }]);

            if (error) throw error;

            toast({
                title: t('common.success'),
                description: t('partyWorkers.successAdd'),
            });

            setNewName('');
            setNewMobile('');
            setIsAddOpen(false);
            fetchWorkers();
        } catch (error) {
            console.error('Error adding worker:', error);
            toast({
                title: t('common.error'),
                description: t('partyWorkers.errorAdd'),
                variant: "destructive"
            });
        }
    };

    const handleDeleteWorker = async (e: React.MouseEvent, id: string) => {
        e.stopPropagation(); // Prevent card click
        if (!confirm(t('partyWorkers.deleteConfirm'))) return;

        try {
            const { error } = await supabase
                .from('party_workers' as any)
                .delete()
                .eq('id', id);

            if (error) throw error;

            setWorkers(prev => prev.filter(w => w.id !== id));
            toast({
                title: t('common.success'),
                description: t('partyWorkers.successDelete'),
            });
        } catch (error) {
            console.error('Error deleting worker:', error);
            toast({
                title: t('common.error'),
                description: t('partyWorkers.errorDelete'),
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
                        <h1 className="text-lg font-semibold">{t('partyWorkers.title')}</h1>
                    </div>

                    <Dialog open={isAddOpen} onOpenChange={setIsAddOpen}>
                        <DialogTrigger asChild>
                            <Button
                                variant="secondary"
                                size="sm"
                                className="bg-white text-primary hover:bg-gray-100 flex items-center gap-2"
                            >
                                <Plus className="w-4 h-4" />
                                {t('partyWorkers.addWorker')}
                            </Button>
                        </DialogTrigger>
                        <DialogContent>
                            <DialogHeader>
                                <DialogTitle>{t('partyWorkers.dialogTitle')}</DialogTitle>
                            </DialogHeader>
                            <div className="space-y-4 py-4">
                                <div className="space-y-2">
                                    <Label htmlFor="name">{t('partyWorkers.nameLabel')}</Label>
                                    <Input
                                        id="name"
                                        value={newName}
                                        onChange={(e) => setNewName(e.target.value)}
                                        placeholder={t('partyWorkers.namePlaceholder')}
                                    />
                                </div>
                                <div className="space-y-2">
                                    <Label htmlFor="mobile">{t('partyWorkers.mobileLabel')}</Label>
                                    <Input
                                        id="mobile"
                                        value={newMobile}
                                        onChange={(e) => setNewMobile(e.target.value)}
                                        placeholder={t('partyWorkers.mobilePlaceholder')}
                                        type="tel"
                                    />
                                </div>
                            </div>
                            <DialogFooter>
                                <Button variant="outline" onClick={() => setIsAddOpen(false)}>{t('partyWorkers.cancel')}</Button>
                                <Button onClick={handleAddWorker}>{t('partyWorkers.saveWorker')}</Button>
                            </DialogFooter>
                        </DialogContent>
                    </Dialog>
                </div>
            </div>

            <div className="p-4 space-y-4">
                {loading ? (
                    <div className="text-center py-10">{t('partyWorkers.loading')}</div>
                ) : workers.length === 0 ? (
                    <div className="flex flex-col items-center justify-center py-10 text-gray-500 gap-2">
                        <User className="w-10 h-10 text-gray-300" />
                        <p>{t('partyWorkers.noWorkers')}</p>
                        <p className="text-sm">{t('partyWorkers.clickToAdd')}</p>
                    </div>
                ) : (
                    workers.map((worker) => (
                        <Card
                            key={worker.id}
                            className="p-4 border-l-4 border-l-primary shadow-sm active:scale-[0.98] transition-transform cursor-pointer"
                            onClick={() => onSelectWorker(worker)}
                        >
                            <div className="flex justify-between items-center">
                                <div className="flex items-center gap-3">
                                    <div className="w-10 h-10 bg-primary/10 rounded-full flex items-center justify-center text-primary">
                                        <User className="w-5 h-5" />
                                    </div>
                                    <div>
                                        <h3 className="font-bold text-lg text-gray-800">{worker.name}</h3>
                                        <div className="flex items-center gap-1 text-sm text-gray-600">
                                            <Phone className="w-3 h-3" />
                                            <span>{worker.mobile}</span>
                                        </div>
                                        {worker.stats && (
                                            <div className="flex gap-3 mt-2 text-xs">
                                                <div className="bg-blue-50 text-blue-700 px-2 py-0.5 rounded-full border border-blue-100">
                                                    {t('partyWorkers.total')}: {worker.stats.total}
                                                </div>
                                                <div className="bg-green-50 text-green-700 px-2 py-0.5 rounded-full border border-green-100">
                                                    {t('partyWorkers.complete')}: {worker.stats.completed}
                                                </div>
                                                <div className="bg-orange-50 text-orange-700 px-2 py-0.5 rounded-full border border-orange-100">
                                                    {t('partyWorkers.pending')}: {worker.stats.pending}
                                                </div>
                                            </div>
                                        )}
                                    </div>
                                </div>
                                <div className="flex items-center gap-2">
                                    <Button
                                        variant="ghost"
                                        size="icon"
                                        className="text-red-500 hover:text-red-700 hover:bg-red-50 h-8 w-8"
                                        onClick={(e) => handleDeleteWorker(e, worker.id)}
                                    >
                                        <Trash2 className="w-4 h-4" />
                                    </Button>
                                    <ChevronRight className="w-5 h-5 text-gray-400" />
                                </div>
                            </div>
                        </Card>
                    ))
                )}
            </div>
        </div>
    );
};

export default PartyWorkerListView;
