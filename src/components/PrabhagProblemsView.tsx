import { useState, useEffect } from 'react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { ArrowLeft, Loader2, Plus, Save } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { useAuth } from '@/contexts/AuthContext';
import { Badge } from '@/components/ui/badge';
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
  DialogFooter,
  DialogClose,
} from "@/components/ui/dialog";
import { Label } from '@/components/ui/label';

interface PrabhagProblemsViewProps {
  onBack: () => void;
}

const PrabhagProblemsView = ({ onBack }: PrabhagProblemsViewProps) => {
  const { t } = useLanguage();
  const { user } = useAuth();
  const [problems, setProblems] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [newProblem, setNewProblem] = useState({ prabhag: '', description: '' });
  const [editingProblem, setEditingProblem] = useState<any | null>(null);
  const [solvedByName, setSolvedByName] = useState('');

  const fetchProblems = async () => {
    setLoading(true);
    const { data, error } = await (supabase as any)
      .from('prabhag_problems')
      .select('*')
      .order('created_at', { ascending: false });

    if (error) {
      toast({ title: t('prabhag.errorFetching'), description: error.message, variant: 'destructive' });
    } else {
      setProblems(data || []);
    }
    setLoading(false);
  };

  useEffect(() => {
    fetchProblems();
  }, []);

  const handleAddProblem = async () => {
    if (!newProblem.prabhag || !newProblem.description) {
      toast({ title: t('prabhag.missingInfo'), description: t('prabhag.pleaseFillBoth'), variant: 'destructive' });
      return;
    }

    const { error } = await (supabase as any).from('prabhag_problems').insert([newProblem]);

    if (error) {
      toast({ title: t('prabhag.errorAdding'), description: error.message, variant: 'destructive' });
    } else {
      toast({ title: t('common.success'), description: t('prabhag.successAdded') });
      setNewProblem({ prabhag: '', description: '' });
      fetchProblems();
    }
  };

  const handleUpdateStatus = async (status: 'Pending' | 'Solved') => {
    if (!editingProblem) return;

    let updates: any = { status };
    if (status === 'Solved') {
      updates.solved_by = solvedByName || user?.name || 'Admin';
      updates.solved_at = new Date().toISOString();
    } else {
      updates.solved_by = null;
      updates.solved_at = null;
    }
    const { error } = await (supabase as any)
      .from('prabhag_problems')
      .update(updates)
      .eq('id', editingProblem.id);

    if (error) {
      toast({ title: t('prabhag.errorUpdating'), description: error.message, variant: 'destructive' });
    } else {
      toast({ title: t('common.success'), description: t('prabhag.successUpdated') });
      setEditingProblem(null);
      setSolvedByName('');
      fetchProblems();
    }
  };

  return (
    <div className="min-h-screen bg-background">
      <div className="bg-primary text-primary-foreground p-4">
        <div className="flex items-center gap-3">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.prabhagproblems')}</h1>
        </div>
      </div>

      <div className="p-4 space-y-6">
        <Card className="card-elevated">
          <CardHeader><CardTitle>{t('prabhag.addNewProblem')}</CardTitle></CardHeader>
          <CardContent className="space-y-4">
            <Input placeholder={t('prabhag.prabhagName')} value={newProblem.prabhag} onChange={(e) => setNewProblem({ ...newProblem, prabhag: e.target.value })} />
            <Textarea placeholder={t('prabhag.problemDescription')} value={newProblem.description} onChange={(e) => setNewProblem({ ...newProblem, description: e.target.value })} />
            <Button onClick={handleAddProblem} className="w-full"><Plus className="w-4 h-4 mr-2" />{t('prabhag.addProblem')}</Button>
          </CardContent>
        </Card>

        <Card className="card-elevated">
          <CardHeader><CardTitle>{t('prabhag.problemList')}</CardTitle></CardHeader>
          <CardContent>
            {loading ? (
              <div className="flex justify-center items-center p-8"><Loader2 className="w-8 h-8 animate-spin" /></div>
            ) : (
              <div className="space-y-4">
                {problems.map((problem) => (
                  <Dialog key={problem.id} onOpenChange={(open) => !open && setEditingProblem(null)}>
                    <DialogTrigger asChild>
                      <div onClick={() => setEditingProblem(problem)} className="p-4 border rounded-lg cursor-pointer hover:bg-secondary/20">
                        <div className="flex justify-between items-start">
                          <div>
                            <p className="font-semibold text-lg">{problem.prabhag}</p>
                            <p className="text-muted-foreground">{problem.description}</p>
                            {problem.status === 'Solved' && problem.solved_by && (
                              <p className="text-xs text-green-600 mt-1">{t('prabhag.solvedByLabel')}: {problem.solved_by}</p>
                            )}
                          </div>
                          <Badge variant={problem.status === 'Solved' ? 'default' : 'destructive'}>{t(`prabhag.status.${problem.status.toLowerCase()}`)}</Badge>
                        </div>
                      </div>
                    </DialogTrigger>
                    <DialogContent>
                      <DialogHeader><DialogTitle>{t('prabhag.updateProblemStatus')}</DialogTitle></DialogHeader>
                      <p><b>{t('prabhag.prabhag')}:</b> {editingProblem?.prabhag}</p>
                      <p><b>{t('prabhag.problem')}:</b> {editingProblem?.description}</p>
                      {editingProblem?.status !== 'Solved' && <div className="grid w-full max-w-sm items-center gap-1.5"><Label htmlFor="solved_by">{t('prabhag.solvedBy')}</Label><Input id="solved_by" placeholder={t('placeholder.enterName')} value={solvedByName} onChange={(e) => setSolvedByName(e.target.value)} /></div>}
                      <DialogFooter>
                        {editingProblem?.status !== 'Solved' && <DialogClose asChild><Button onClick={() => handleUpdateStatus('Solved')}><Save className="w-4 h-4 mr-2" />{t('prabhag.markAsSolved')}</Button></DialogClose>}
                        {editingProblem?.status !== 'Pending' && <DialogClose asChild><Button variant="outline" onClick={() => handleUpdateStatus('Pending')}>{t('prabhag.markAsPending')}</Button></DialogClose>}
                      </DialogFooter>
                    </DialogContent>
                  </Dialog>
                ))}
              </div>
            )}
          </CardContent>
        </Card>
      </div>
    </div>
  );
};

export default PrabhagProblemsView;