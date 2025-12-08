import { useState, useEffect, useMemo } from 'react';
import { Card, CardHeader, CardTitle, CardContent } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search, Save, Loader2 } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { Checkbox } from '@/components/ui/checkbox';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Badge } from '@/components/ui/badge';
import { toast } from '@/hooks/use-toast';
import { VoiceInput } from '@/components/VoiceInput';

interface FavourAllocationViewProps {
    onBack: () => void;
}

const CasteFavourAllocationView = ({ onBack }: FavourAllocationViewProps) => {

    const { t } = useLanguage();

    // Create party options with translation keys
    const partyOptions = [
        { value: 'BJP', label: t('party.bjp') },
        { value: 'Congress', label: t('party.congress') },
        { value: 'Rashtravadi Congress (SP)', label: t('party.ncp_sp') },
        { value: 'Rashtravadi Congress (AP)', label: t('party.ncp_ap') },
        { value: 'Shiv Sena (Uddhav Thackeray)', label: t('party.shivSena_uddhav') },
        { value: 'Shiv Sena (Shinde)', label: t('party.shivSena_shinde') },
        { value: 'MNS (Maharashtra Navnirman Sena)', label: t('party.mns') },
        { value: 'Vanchit Aghadi', label: t('party.vanchit') },
        { value: 'Prahar', label: t('party.prahar') },
        { value: 'Shetkari Kamgar Paksha (Shekap)', label: t('party.shetkari') },
        { value: 'Communist Party', label: t('party.communist') },
        { value: 'AIMIM', label: t('party.aimim') },
        { value: 'Other', label: t('party.other') }
    ];

    const [searchTerm, setSearchTerm] = useState('');
    const [castes, setCastes] = useState<{ caste: string; count: number }[]>([]);
    const [loading, setLoading] = useState(false);
    const [selectedCastes, setSelectedCastes] = useState<string[]>([]);
    const [selectedParty, setSelectedParty] = useState<string>('');

    useEffect(() => {
        const fetchCastes = async () => {
            try {
                setLoading(true);

                // Use optimized RPC function to get caste counts
                const { data, error } = await supabase.rpc('get_caste_with_counts');

                if (error) {
                    console.error('Failed to fetch castes:', error);
                    throw error;
                }

                // Transform the data to match the expected format
                const formattedCastes = (data || []).map((item: any) => ({
                    caste: item.caste_name,
                    count: parseInt(item.count as string, 10)
                }));

                setCastes(formattedCastes);
            } catch (err) {
                console.error('Failed to fetch castes:', err);
                toast({ title: t('casteFavour.error'), description: t('casteFavour.errorLoadCastes'), variant: 'destructive' });
            } finally {
                setLoading(false);
            }
        };

        fetchCastes();
    }, []);

    const filteredCastes = useMemo(() =>
        castes.filter(c =>
            c.caste.toLowerCase().includes(searchTerm.toLowerCase())
        ), [castes, searchTerm]
    );

    const handleCasteSelect = (caste: string, isSelected: boolean) => {
        setSelectedCastes(prev =>
            isSelected ? [...prev, caste] : prev.filter(c => c !== caste)
        );
    };

    // Helper function to get translated caste name
    const getCasteLabel = (casteName: string): string => {
        const casteKey = casteName.toLowerCase().replace(/\s+/g, '');
        const translationKey = `caste.name.${casteKey}`;
        const translated = t(translationKey);
        // If translation key doesn't exist, return original name
        return translated === translationKey ? casteName : translated;
    };

    const handlePartyInputChange = (party: string) => {
        setSelectedParty(party);
    };

    const handleSaveParty = async () => {
        setLoading(true);
        if (!selectedParty) {
            toast({ title: t('casteFavour.noPartySelected'), description: t('casteFavour.pleaseSelectParty'), variant: 'destructive' });
            setLoading(false);
            return;
        }

        if (selectedCastes.length === 0) {
            toast({ title: t('casteFavour.noCasteSelected'), description: t('casteFavour.pleaseSelectCaste'), variant: 'destructive' });
            setLoading(false);
            return;
        }

        try {
            // Update party affiliation for selected castes
            const updates = selectedCastes.map(caste => {
                let query = supabase.from('voters').update({ party: selectedParty });

                if (caste === 'Others') {
                    // This is tricky. 'Others' usually means empty or null. 
                    // If we want to update all 'Others', we should target where caste is null or empty.
                    return query.or('caste.is.null,caste.eq.""');
                } else {
                    return query.eq('caste', caste);
                }
            });

            const results = await Promise.all(updates);
            const errors = results.filter((res: any) => res && res.error);

            if (errors.length > 0) {
                throw new Error(errors.map(e => e.error?.message).join('\n'));
            }

            toast({ title: t('casteFavour.success'), description: t('casteFavour.successPartyDesc') });
            setSelectedCastes([]);
            setSelectedParty('');
        } catch (error: any) {
            console.error('Failed to save party:', error);
            toast({ title: t('casteFavour.error'), description: error.message || t('casteFavour.errorUpdateParty'), variant: 'destructive' });
        } finally {
            setLoading(false);
        }
    };

    return (
        <div className="min-h-screen bg-background">
            <div className="bg-primary text-primary-foreground p-4">
                <div className="flex items-center gap-3 mb-4">
                    <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
                        <ArrowLeft className="w-4 h-4" />
                    </Button>
                    <h1 className="text-lg font-semibold">{t('reports.favourwise')} {t('favour.allocation')}</h1>
                </div>
            </div>

            <div className="p-4 space-y-6">
                <Card className="p-4 card-elevated">
                    <CardHeader>
                        <CardTitle>{t('casteFavour.selectCastes')}</CardTitle>
                        <div className="relative pt-2">
                            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground z-10" />
                            <VoiceInput placeholder={t('casteFavour.searchCaste')} value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10" />
                        </div>
                    </CardHeader>
                    <CardContent className="max-h-96 overflow-y-auto space-y-2">
                        {loading && castes.length === 0 ? <p>{t('casteFavour.loading')}</p> :
                            filteredCastes.map(({ caste, count }) => (
                                <div key={caste} className="flex items-center space-x-2">
                                    <Checkbox
                                        id={caste}
                                        checked={selectedCastes.includes(caste)}
                                        onCheckedChange={(checked) => handleCasteSelect(caste, !!checked)}
                                    />
                                    <Label htmlFor={caste} className="flex-1 cursor-pointer">
                                        {getCasteLabel(caste)} <span className="text-muted-foreground">({count})</span>
                                    </Label>
                                </div>
                            ))
                        }
                    </CardContent>
                </Card>

                {selectedCastes.length > 0 && (
                    <Card className="p-4 card-elevated">
                        <CardHeader>
                            <CardTitle>{t('casteFavour.assignParty')}</CardTitle>
                        </CardHeader>
                        <CardContent className="space-y-4">
                            <div className="space-y-2">
                                <Label>{t('casteFavour.selectedCastes')}</Label>
                                <div className="flex flex-wrap gap-2 rounded-md border p-2 min-h-[40px]">
                                    {selectedCastes.map(caste => (
                                        <Badge key={caste} variant="secondary">{caste}</Badge>
                                    ))}
                                </div>
                            </div>
                            <Select value={selectedParty} onValueChange={handlePartyInputChange}>
                                <SelectTrigger>
                                    <SelectValue placeholder={t('casteFavour.selectParty')} />
                                </SelectTrigger>
                                <SelectContent>
                                    {partyOptions.map(option => (
                                        <SelectItem key={option.value} value={option.value}>{option.label}</SelectItem>
                                    ))}
                                </SelectContent>
                            </Select>
                            <Button onClick={handleSaveParty} disabled={loading} className="w-full mt-4">
                                {loading ? <Loader2 className="w-4 h-4 mr-2 animate-spin" /> : <Save className="w-4 h-4 mr-2" />}
                                {t('casteFavour.saveParty')}
                            </Button>
                        </CardContent>
                    </Card>
                )}
            </div>
        </div>
    );
};

export default CasteFavourAllocationView;
