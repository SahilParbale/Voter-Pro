import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { ArrowLeft, UserPlus, Trash2, Loader2 } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';

interface PartyWorkerViewProps {
  onBack: () => void;
}

const PartyWorkerView = ({ onBack }: PartyWorkerViewProps) => {
  const { t } = useLanguage();
  const [workers, setWorkers] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [newWorker, setNewWorker] = useState({ name: '', mobile: '', email: '', address: '', allocation_area: '' });

  useEffect(() => {
    fetchWorkers();
  }, []);

  const fetchWorkers = async () => {
    setLoading(true);
    const { data, error } = await supabase.from('party_workers').select('*').order('created_at', { ascending: false });
    if (error) {
      toast({ title: 'Error fetching workers', description: error.message, variant: 'destructive' });
    } else {
      setWorkers(data || []);
    }
    setLoading(false);
  };

  const handleInputChange = (field: string, value: string) => {
    setNewWorker(prev => ({ ...prev, [field]: value }));
  };

  const handleAddWorker = async () => {
    if (!newWorker.name || !newWorker.mobile) {
      toast({ title: 'Validation Error', description: 'Name and Mobile are required.', variant: 'destructive' });
      return;
    }
    setLoading(true);
    const { error } = await supabase.from('party_workers').insert([newWorker]);
    if (error) {
      toast({ title: 'Error adding worker', description: error.message, variant: 'destructive' });
    } else {
      toast({ title: 'Success', description: 'Party worker added successfully.' });
      setNewWorker({ name: '', mobile: '', email: '', address: '', allocation_area: '' });
      await fetchWorkers();
    }
    setLoading(false);
  };

  const handleDeleteWorker = async (id: string) => {
    if (!window.confirm('Are you sure you want to delete this worker?')) return;
    setLoading(true);
    const { error } = await supabase.from('party_workers').delete().eq('id', id);
    if (error) {
      toast({ title: 'Error deleting worker', description: error.message, variant: 'destructive' });
    } else {
      toast({ title: 'Success', description: 'Party worker deleted.' });
      await fetchWorkers();
    }
    setLoading(false);
  };

  return (
    <div className="min-h-screen bg-background">
      <div className=" bg-primary text-primary-foreground p-4">
        <div className="flex items-center gap-3 mb-4">
          <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
            <ArrowLeft className="w-4 h-4" />
          </Button>
          <h1 className="text-lg font-semibold">{t('reports.partyworkermanagement')}</h1>
        </div>
      </div>

      <div className="p-4 space-y-6">
        <Card className="p-4 card-elevated">
          <h2 className="text-lg font-semibold mb-4 border-b pb-2">{t('partyWorker.addNewWorker')}</h2>
          <div className="space-y-3">
            <Input placeholder={t('partyWorker.name')} value={newWorker.name} onChange={(e) => handleInputChange('name', e.target.value)} />
            <Input placeholder={t('partyWorker.mobileNumber')} value={newWorker.mobile} onChange={(e) => handleInputChange('mobile', e.target.value)} />
            <Input placeholder={t('partyWorker.email')} value={newWorker.email} onChange={(e) => handleInputChange('email', e.target.value)} />
            <Input placeholder={t('partyWorker.address')} value={newWorker.address} onChange={(e) => handleInputChange('address', e.target.value)} />
            <Input placeholder={t('partyWorker.allocationArea')} value={newWorker.allocation_area} onChange={(e) => handleInputChange('allocation_area', e.target.value)} />
            <Button onClick={handleAddWorker} disabled={loading} className="w-full">
              {loading ? <Loader2 className="w-4 h-4 mr-2 animate-spin" /> : <UserPlus className="w-4 h-4 mr-2" />}
              {t('partyWorker.addWorker')}
            </Button>
          </div>
        </Card>

        <Card className="p-4 card-elevated">
          <h2 className="text-lg font-semibold mb-4 border-b pb-2">{t('partyWorker.workerList')}</h2>
          <div className="space-y-3">
            {loading && workers.length === 0 ? <p>Loading workers...</p> : workers.length === 0 ? <p>No workers found.</p> : null}
            {workers.map((worker) => (
              <div key={worker.id} className="flex items-center justify-between p-3 bg-secondary/20 rounded-lg">
                <div>
                  <p className="font-semibold">{worker.name}</p>
                  <p className="text-sm text-muted-foreground">{worker.mobile} {worker.email && `• ${worker.email}`}</p>
                  {worker.address && <p className="text-xs text-muted-foreground">Address: {worker.address}</p>}
                  {worker.allocation_area && (
                    <p className="text-xs text-muted-foreground">Area: {worker.allocation_area}</p>
                  )}
                </div>
                <Button variant="ghost" size="icon" onClick={() => handleDeleteWorker(worker.id)} disabled={loading}>
                  <Trash2 className="w-4 h-4 text-destructive" />
                </Button>
              </div>
            ))}
          </div>
        </Card>
      </div>
    </div>
  );
};

export default PartyWorkerView;