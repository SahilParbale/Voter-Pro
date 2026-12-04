import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Badge } from '@/components/ui/badge';
import {
  ArrowLeft, HelpCircle, Send, MessageSquare, Bug, Lightbulb, AlertTriangle,
  CheckCircle, Clock, User, Loader2
} from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';
import { toast } from '@/hooks/use-toast';
import { useAuth } from '@/contexts/AuthContext';
import { supabase } from '@/integrations/supabase/client';

interface QueryViewProps {
  onBack: () => void;
}

const QueryView = ({ onBack }: QueryViewProps) => {
  const { t } = useLanguage();
  const { user } = useAuth();
  const [activeView, setActiveView] = useState<'submit' | 'list'>('submit');
  const [loading, setLoading] = useState(false);

  // Query form state
  const [queryData, setQueryData] = useState({
    title: '',
    category: '',
    priority: '',
    description: ''
  });

  // Mock queries data
  const [queries, setQueries] = useState<any[]>([]);

  useEffect(() => {
    if (activeView === 'list') {
      fetchUserQueries();
    }
  }, [activeView]);

  const fetchUserQueries = async () => {
    setLoading(true);
    let query = (supabase as any)
      .from('queries')
      .select('*');

    if (user?.id) {
      query = query.eq('user_id', user.id);
    }

    const { data, error } = await query.order('created_at', { ascending: false });

    if (error) {
      toast({ title: 'Error fetching queries', description: error.message, variant: 'destructive' });
    } else {
      setQueries(data || []);
    }
    setLoading(false);
  };

  const handleSubmit = async () => {
    if (!queryData.title || !queryData.category || !queryData.description) {
      toast({
        title: t('query.incompleteForm'),
        description: t('query.fillAllFields'),
        variant: "destructive"
      });
      return;
    }
    setLoading(true);
    const payload: Record<string, any> = {
      ...queryData,
      user_name: user?.name || 'Guest',
    };
    if (user?.id) {
      payload.user_id = user.id;
    }
    const { error } = await (supabase as any).from('queries').insert([payload]);
    setLoading(false);

    if (error) {
      toast({ title: 'Error submitting query', description: error.message, variant: 'destructive' });
      return;
    }

    toast({
      title: t('query.querySubmitted'),
      description: t('query.querySubmittedDesc'),
    });

    setQueryData({
      title: '',
      category: '',
      priority: '',
      description: ''
    });
  };

  const getStatusIcon = (status: string) => {
    switch (status) {
      case 'Completed':
      case t('query.status.completed'):
        return <CheckCircle className="w-4 h-4 text-success" />;
      case 'In Progress':
      case t('query.status.inProgress'):
        return <Clock className="w-4 h-4 text-warning" />;
      default:
        return <MessageSquare className="w-4 h-4 text-primary" />;
    }
  };

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'Completed':
        return 'bg-success text-success-foreground';
      case 'In Progress':
        return 'bg-warning text-warning-foreground';
      case 'Under Review':
        return 'bg-primary text-primary-foreground';
      default:
        return 'bg-muted text-muted-foreground';
    }
  };

  const getPriorityColor = (priority: string) => {
    switch (priority) {
      case 'High':
        return 'bg-destructive text-destructive-foreground';
      case 'Medium':
        return 'bg-warning text-warning-foreground';
      case 'Low':
        return 'bg-success text-success-foreground';
      default:
        return 'bg-muted text-muted-foreground';
    }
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
          <h1 className="text-lg font-semibold">{t('query.title')}</h1>
        </div>

        {/* Tab Navigation */}
        <div className="flex gap-2">
          <Button
            variant={activeView === 'submit' ? 'secondary' : 'ghost'}
            size="sm"
            onClick={() => setActiveView('submit')}
            className={activeView === 'submit' ? 'bg-white/20 text-primary-foreground' : 'text-primary-foreground hover:bg-white/10'}
          >
            {t('query.submitQuery')}
          </Button>
          <Button
            variant={activeView === 'list' ? 'secondary' : 'ghost'}
            size="sm"
            onClick={() => setActiveView('list')}
            className={activeView === 'list' ? 'bg-white/20 text-primary-foreground' : 'text-primary-foreground hover:bg-white/10'}
          >
            {t('query.myQueries')}
          </Button>
        </div>
      </div>

      <div className="p-4">
        {activeView === 'submit' ? (
          <Card className="card-elevated p-6 border-border">
            <div className="flex items-center gap-3 mb-6">
              <HelpCircle className="w-5 h-5" />
              <h3 className="text-lg font-semibold">{t('query.submitNewQuery')}</h3>
            </div>

            <div className="space-y-4">
              <div>
                <label className="text-sm font-medium text-foreground mb-2 block">
                  {t('query.queryTitle')} *
                </label>
                <Input
                  value={queryData.title}
                  onChange={(e) => setQueryData({ ...queryData, title: e.target.value })}
                  placeholder={t('query.queryTitlePlaceholder')}
                />
              </div>

              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                  <label className="text-sm font-medium text-foreground mb-2 block">
                    {t('query.category')} *
                  </label>
                  <Select
                    value={queryData.category}
                    onValueChange={(value) => setQueryData({ ...queryData, category: value })}
                  >
                    <SelectTrigger>
                      <SelectValue placeholder={t('query.selectCategory')} />
                    </SelectTrigger>
                    <SelectContent>
                      <SelectItem value="bug">
                        <div className="flex items-center gap-2">
                          <Bug className="w-4 h-4" />
                          {t('query.category.bug')}
                        </div>
                      </SelectItem>
                      <SelectItem value="feature">
                        <div className="flex items-center gap-2">
                          <Lightbulb className="w-4 h-4" />
                          {t('query.category.feature')}
                        </div>
                      </SelectItem>
                      <SelectItem value="enhancement">
                        <div className="flex items-center gap-2">
                          <AlertTriangle className="w-4 h-4" />
                          {t('query.category.enhancement')}
                        </div>
                      </SelectItem>
                      <SelectItem value="support">
                        <div className="flex items-center gap-2">
                          <HelpCircle className="w-4 h-4" />
                          {t('query.category.support')}
                        </div>
                      </SelectItem>
                    </SelectContent>
                  </Select>
                </div>

                <div>
                  <label className="text-sm font-medium text-foreground mb-2 block">
                    {t('query.priority')}
                  </label>
                  <Select
                    value={queryData.priority}
                    onValueChange={(value) => setQueryData({ ...queryData, priority: value })}
                  >
                    <SelectTrigger>
                      <SelectValue placeholder={t('query.selectPriority')} />
                    </SelectTrigger>
                    <SelectContent>
                      <SelectItem value="low">{t('query.priority.low')}</SelectItem>
                      <SelectItem value="medium">{t('query.priority.medium')}</SelectItem>
                      <SelectItem value="high">{t('query.priority.high')}</SelectItem>
                      <SelectItem value="critical">{t('query.priority.critical')}</SelectItem>
                    </SelectContent>
                  </Select>
                </div>
              </div>

              <div>
                <label className="text-sm font-medium text-foreground mb-2 block">
                  {t('query.detailedDescription')} *
                </label>
                <Textarea
                  value={queryData.description}
                  onChange={(e) => setQueryData({ ...queryData, description: e.target.value })}
                  placeholder={t('query.descriptionPlaceholder')}
                  rows={6}
                />
              </div>

              <Button onClick={handleSubmit} disabled={loading} className="w-full btn-dashboard">
                {loading ? <Loader2 className="w-4 h-4 mr-2 animate-spin" /> : <Send className="w-4 h-4 mr-2" />}
                {t('query.submitButton')}
              </Button>
            </div>
          </Card>
        ) : (
          <div className="space-y-4">
            <div className="flex items-center justify-between">
              <h3 className="text-lg font-semibold">{t('query.yourQueries')}</h3>
              <Badge variant="secondary">{queries.length} {t('query.total')}</Badge>
            </div>
            {loading ? (
              <div className="flex justify-center items-center p-8"><Loader2 className="w-8 h-8 animate-spin" /></div>
            ) : (
              queries.map((query) => (
                <Card key={query.id} className="card-elevated p-6 border-border">
                  <div className="flex items-start justify-between mb-4">
                    <div className="flex-1">
                      <div className="flex items-center gap-2 mb-2">
                        <h4 className="font-semibold text-foreground">{query.title}</h4>
                        <Badge className={getStatusColor(query.status)}>
                          {getStatusIcon(query.status)}
                          <span className="ml-1">{query.status}</span>
                        </Badge>
                      </div>
                      <p className="text-sm text-muted-foreground mb-3">{query.description}</p>

                      <div className="flex items-center gap-4 text-xs text-muted-foreground">
                        <div className="flex items-center gap-1">
                          <User className="w-3 h-3" />
                          {query.user_name}
                        </div>
                        <div>{new Date(query.created_at).toLocaleString()}</div>
                        <Badge variant="outline" className={getPriorityColor(query.priority)}>
                          {query.priority}
                        </Badge>
                        <Badge variant="outline">{query.category}</Badge>
                      </div>
                    </div>
                  </div>

                  {query.response && (
                    <div className="mt-4 p-3 bg-muted rounded-lg">
                      <div className="text-sm font-medium text-foreground mb-1">{t('query.response')}</div>
                      <div className="text-sm text-muted-foreground">{query.response}</div>
                    </div>
                  )}
                </Card>
              ))
            )}

            {queries.length === 0 && (
              <Card className="card-elevated p-12 text-center border-border">
                <MessageSquare className="w-16 h-16 text-muted-foreground mx-auto mb-4" />
                <h3 className="text-lg font-semibold text-foreground mb-2">{t('query.noQueriesFound')}</h3>
                <p className="text-muted-foreground mb-4">{t('query.noQueriesDesc')}</p>
                <Button onClick={() => setActiveView('submit')} className="btn-dashboard">
                  {t('query.submitFirstQuery')}
                </Button>
              </Card>
            )}
          </div>
        )}
      </div>
    </div>
  );
};

export default QueryView;