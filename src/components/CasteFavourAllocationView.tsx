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
    const favourOptions = [
        'Supporter', 'Opponent', 'Neutral', 'Doubtful', 'Voted'
    ];

    const [searchTerm, setSearchTerm] = useState('');
    const [castes, setCastes] = useState<{ caste: string; count: number }[]>([]);
    const [loading, setLoading] = useState(false);
    const [selectedCastes, setSelectedCastes] = useState<string[]>([]);
    const [selectedFavour, setSelectedFavour] = useState<string>('');

    useEffect(() => {
        const fetchCastes = async () => {
            try {
                setLoading(true);

                const voters = [];
                const pageSize = 1000;
                let page = 0;
                let hasMore = true;

                while (hasMore) {
                    const { data, error } = await supabase
                        .from('voters')
                        .select('caste')
                        .range(page * pageSize, (page + 1) * pageSize - 1);

                    if (error) throw error;

                    if (data && data.length > 0) {
                        voters.push(...data);
                        page++;
                    } else {
                        hasMore = false;
                    }
                }

                const casteGroups: { [key: string]: { caste: string; count: number } } = {};
                voters.forEach((voter: any) => {
                    const caste = (voter.caste || '').trim();
                    const casteKey = caste || 'Others';
                    const key = casteKey.toLowerCase();

                    if (!casteGroups[key]) {
                        casteGroups[key] = { caste: casteKey, count: 0 };
                    }
                    casteGroups[key].count++;
                });

                const sortedCastes = Object.values(casteGroups).sort((a, b) => b.count - a.count);
                setCastes(sortedCastes);
            } catch (err) {
                console.error('Failed to fetch castes:', err);
                toast({ title: 'Error', description: 'Could not load caste data.', variant: 'destructive' });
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

    const handleFavourInputChange = (favour: string) => {
        setSelectedFavour(favour);
    };

    const handleSaveFavour = async () => {
        setLoading(true);
        if (!selectedFavour) {
            toast({ title: 'No Favour Selected', description: 'Please select a favour status to assign.', variant: 'destructive' });
            setLoading(false);
            return;
        }

        if (selectedCastes.length === 0) {
            toast({ title: 'No Caste Selected', description: 'Please select at least one caste.', variant: 'destructive' });
            setLoading(false);
            return;
        }

        try {
            // We need to handle "Others" separately or map it correctly if it means NULL or empty string in DB
            // Assuming "Others" in UI maps to empty string or NULL in DB for query purposes, 
            // but here we are updating based on the caste value.

            const updates = selectedCastes.map(caste => {
                let query = supabase.from('voters').update({ favor_status: selectedFavour });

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

            toast({ title: 'Success', description: 'Favour status updated successfully.' });
            setSelectedCastes([]);
            setSelectedFavour('');
        } catch (error: any) {
            console.error('Failed to save favour:', error);
            toast({ title: 'Error', description: error.message || 'Failed to update favour status.', variant: 'destructive' });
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
                    <h1 className="text-lg font-semibold">{t('reports.favourwise')} Allocation</h1>
                </div>
            </div>

            <div className="p-4 space-y-6">
                <Card className="p-4 card-elevated">
                    <CardHeader>
                        <CardTitle>Select Castes</CardTitle>
                        <div className="relative pt-2">
                            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground z-10" />
                            <VoiceInput placeholder="Search caste..." value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10" />
                        </div>
                    </CardHeader>
                    <CardContent className="max-h-96 overflow-y-auto space-y-2">
                        {loading && castes.length === 0 ? <p>Loading...</p> :
                            filteredCastes.map(({ caste, count }) => (
                                <div key={caste} className="flex items-center space-x-2">
                                    <Checkbox
                                        id={caste}
                                        checked={selectedCastes.includes(caste)}
                                        onCheckedChange={(checked) => handleCasteSelect(caste, !!checked)}
                                    />
                                    <Label htmlFor={caste} className="flex-1 cursor-pointer">
                                        {caste} <span className="text-muted-foreground">({count})</span>
                                    </Label>
                                </div>
                            ))
                        }
                    </CardContent>
                </Card>

                {selectedCastes.length > 0 && (
                    <Card className="p-4 card-elevated">
                        <CardHeader>
                            <CardTitle>Assign Favour Status</CardTitle>
                        </CardHeader>
                        <CardContent className="space-y-4">
                            <div className="space-y-2">
                                <Label>Selected Castes:</Label>
                                <div className="flex flex-wrap gap-2 rounded-md border p-2 min-h-[40px]">
                                    {selectedCastes.map(caste => (
                                        <Badge key={caste} variant="secondary">{caste}</Badge>
                                    ))}
                                </div>
                            </div>
                            <Select value={selectedFavour} onValueChange={handleFavourInputChange}>
                                <SelectTrigger>
                                    <SelectValue placeholder="Select favour status" />
                                </SelectTrigger>
                                <SelectContent>
                                    {favourOptions.map(option => (
                                        <SelectItem key={option} value={option}>{option}</SelectItem>
                                    ))}
                                </SelectContent>
                            </Select>
                            <Button onClick={handleSaveFavour} disabled={loading} className="w-full mt-4">
                                {loading ? <Loader2 className="w-4 h-4 mr-2 animate-spin" /> : <Save className="w-4 h-4 mr-2" />}
                                Save Favour Status
                            </Button>
                        </CardContent>
                    </Card>
                )}
            </div>
        </div>
    );
};

export default CasteFavourAllocationView;
