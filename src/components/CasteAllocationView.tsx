import { useState, useEffect, useMemo } from 'react';
import { Card, CardHeader, CardTitle, CardContent } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { VoiceInput } from '@/components/VoiceInput';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search, Save, Loader2 } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';
import { Checkbox } from '@/components/ui/checkbox';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Badge } from '@/components/ui/badge';
import { toast } from '@/hooks/use-toast';

interface CasteAllocationViewProps {
    onBack: () => void;
}

const CasteAllocationView = ({ onBack }: CasteAllocationViewProps) => {
    const { t } = useLanguage();

    // Create caste options with translation keys
    const casteOptions = [
        { value: 'Hindu', label: t('caste.option.hindu') },
        { value: 'Muslim', label: t('caste.option.muslim') },
        { value: 'Christian', label: t('caste.option.christian') },
        { value: 'Jain', label: t('caste.option.jain') },
        { value: 'Buddhist', label: t('caste.option.buddhist') },
        { value: 'Sikh', label: t('caste.option.sikh') },
        { value: 'Brahmin', label: t('caste.option.brahmin') },
        { value: 'Parsi', label: t('caste.option.parsi') },
        { value: 'Mali', label: t('caste.option.mali') },
        { value: 'SC/ST', label: t('caste.option.scst') },
        { value: 'Kannada', label: t('caste.option.kannada') },
        { value: 'Tamil', label: t('caste.option.tamil') },
        { value: 'Telugu', label: t('caste.option.telugu') },
        { value: 'Keralite', label: t('caste.option.keralite') },
        { value: 'Gujarati', label: t('caste.option.gujarati') },
        { value: 'Marwadi', label: t('caste.option.marwadi') },
        { value: 'Bengali', label: t('caste.option.bengali') },
        { value: 'UP/MP', label: t('caste.option.upmp') },
        { value: 'Punjabi', label: t('caste.option.punjabi') },
        { value: 'Other', label: t('caste.option.other') }
    ];


    const [searchTerm, setSearchTerm] = useState('');
    const [firstNameSearchTerm, setFirstNameSearchTerm] = useState('');
    const [lastNames, setLastNames] = useState<{ lastName: string; count: number }[]>([]);
    const [firstNames, setFirstNames] = useState<{ firstName: string; count: number }[]>([]);
    const [loading, setLoading] = useState(false);

    const [selectedLastNames, setSelectedLastNames] = useState<string[]>([]);
    const [selectedFirstNames, setSelectedFirstNames] = useState<string[]>([]);
    const [selectedCaste, setSelectedCaste] = useState<string>('');

    useEffect(() => {
        const fetchNames = async () => {
            try {
                setLoading(true);

                // Fetch last names using RPC function
                const { data: lastNamesData, error: lastNamesError } = await supabase
                    .rpc('get_last_names_with_counts');

                if (lastNamesError) {
                    console.error('Failed to fetch last names:', lastNamesError);
                    throw lastNamesError;
                }

                // Fetch first names using RPC function
                const { data: firstNamesData, error: firstNamesError } = await supabase
                    .rpc('get_first_names_with_counts');

                if (firstNamesError) {
                    console.error('Failed to fetch first names:', firstNamesError);
                    throw firstNamesError;
                }

                // Transform the data to match the expected format
                const lastNamesFormatted = (lastNamesData || []).map((item: any) => ({
                    lastName: item.last_name,
                    count: parseInt(item.count as string, 10)
                }));

                const firstNamesFormatted = (firstNamesData || []).map((item: any) => ({
                    firstName: item.first_name,
                    count: parseInt(item.count as string, 10)
                }));

                setLastNames(lastNamesFormatted);
                setFirstNames(firstNamesFormatted);
            } catch (err) {
                console.error('Failed to fetch names:', err);
                toast({ title: t('caste.error'), description: t('caste.errorLoadNames'), variant: 'destructive' });
            } finally {
                setLoading(false);
            }
        };

        fetchNames();
    }, []);

    const filteredLastNames = useMemo(() =>
        lastNames.filter(ln =>
            ln.lastName.toLowerCase().includes(searchTerm.toLowerCase())
        ), [lastNames, searchTerm]
    );

    const filteredFirstNames = useMemo(() =>
        firstNames.filter(fn =>
            fn.firstName.toLowerCase().includes(firstNameSearchTerm.toLowerCase())
        ), [firstNames, firstNameSearchTerm]
    );

    const handleLastNameSelect = (lastName: string, isSelected: boolean) => {
        setSelectedLastNames(prev =>
            isSelected ? [...prev, lastName] : prev.filter(ln => ln !== lastName)
        );
        if (!isSelected) {
            // This logic is no longer needed with a single caste input
        }
    };

    const handleFirstNameSelect = (firstName: string, isSelected: boolean) => {
        setSelectedFirstNames(prev =>
            isSelected ? [...prev, firstName] : prev.filter(fn => fn !== firstName)
        );
        if (!isSelected) {
            // This logic is no longer needed with a single caste input
        }
    };

    const combinedSelectedNames = useMemo(
        () => [...selectedLastNames, ...selectedFirstNames],
        [selectedLastNames, selectedFirstNames]
    );
    const handleCasteInputChange = (caste: string) => {
        setSelectedCaste(caste);
    };

    const handleSaveCastes = async () => {
        setLoading(true);
        if (!selectedCaste) {
            toast({ title: t('caste.noCasteSelected'), description: t('caste.pleaseSelectCaste'), variant: 'destructive' });
            setLoading(false);
            return;
        }

        const updates = combinedSelectedNames.map((name) => {
            if (selectedLastNames.includes(name)) {
                // Match names ending with the last name (e.g., "% शेख" or "% Sheikh")
                // Using ILIKE for case-insensitive matching
                return supabase
                    .from('voters')
                    .update({ caste: selectedCaste })
                    .or(`applicant_full_name.ilike.% ${name},applicant_full_name_l1.ilike.% ${name}`);
            } else if (selectedFirstNames.includes(name)) {
                // Match names starting with the first name
                return supabase
                    .from('voters')
                    .update({ caste: selectedCaste })
                    .or(`applicant_full_name.ilike.${name}%,applicant_full_name_l1.ilike.${name}%`);
            }
            return Promise.resolve({ error: null });
        });

        try {
            const results = await Promise.all(updates);
            const errors = results.filter((res: any) => res && res.error);
            if (errors.length > 0) {
                throw new Error(errors.map(e => e.error?.message).join('\n'));
            }
            toast({ title: t('caste.success'), description: t('caste.successDesc') });
            setSelectedFirstNames([]);
            setSelectedLastNames([]);
            setSelectedCaste('');
        } catch (error: any) {
            console.error('Failed to save castes:', error);
            toast({ title: t('caste.error'), description: error.message || t('caste.errorUpdate'), variant: 'destructive' });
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
                    <h1 className="text-lg font-semibold">{t('reports.castallocation')}</h1>
                </div>
            </div>

            <div className="p-4 space-y-6">
                <Card className="p-4 card-elevated">
                    <CardHeader>
                        <CardTitle>{t('caste.selectSurnames')}</CardTitle>
                        <div className="relative pt-2">
                            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground z-10" />
                            <VoiceInput placeholder={t('caste.searchLastName')} value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10" />
                        </div>
                    </CardHeader>
                    <CardContent className="max-h-60 overflow-y-auto space-y-2">
                        {loading && lastNames.length === 0 ? <p>{t('caste.loading')}</p> :
                            filteredLastNames.map(({ lastName, count }) => (
                                <div key={lastName} className="flex items-center space-x-2">
                                    <Checkbox
                                        id={lastName}
                                        checked={selectedLastNames.includes(lastName)}
                                        onCheckedChange={(checked) => handleLastNameSelect(lastName, !!checked)}
                                    />
                                    <Label htmlFor={lastName} className="flex-1 cursor-pointer">
                                        {lastName} <span className="text-muted-foreground">({count})</span>
                                    </Label>
                                </div>
                            ))
                        }
                    </CardContent>
                </Card>

                <Card className="p-4 card-elevated">
                    <CardHeader>
                        <CardTitle>{t('caste.selectFirstNames')}</CardTitle>
                        <div className="relative pt-2">
                            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground z-10" />
                            <VoiceInput placeholder={t('caste.searchFirstName')} value={firstNameSearchTerm} onChange={(e) => setFirstNameSearchTerm(e.target.value)} className="pl-10" />
                        </div>
                    </CardHeader>
                    <CardContent className="max-h-60 overflow-y-auto space-y-2">
                        {loading && firstNames.length === 0 ? <p>{t('caste.loading')}</p> :
                            filteredFirstNames.map(({ firstName, count }) => (
                                <div key={firstName} className="flex items-center space-x-2">
                                    <Checkbox
                                        id={firstName}
                                        checked={selectedFirstNames.includes(firstName)}
                                        onCheckedChange={(checked) => handleFirstNameSelect(firstName, !!checked)}
                                    />
                                    <Label htmlFor={firstName} className="flex-1 cursor-pointer">
                                        {firstName} <span className="text-muted-foreground">({count})</span>
                                    </Label>
                                </div>
                            ))
                        }
                    </CardContent>
                </Card>

                {(selectedLastNames.length > 0 || selectedFirstNames.length > 0) && (
                    <Card className="p-4 card-elevated">
                        <CardHeader>
                            <CardTitle>{t('caste.assignCaste')}</CardTitle>
                        </CardHeader>
                        <CardContent className="space-y-4">
                            <div className="space-y-2">
                                <Label>{t('caste.selectedNames')}</Label>
                                <div className="flex flex-wrap gap-2 rounded-md border p-2 min-h-[40px]">
                                    {combinedSelectedNames.length > 0 ? (
                                        combinedSelectedNames.map(name => (
                                            <Badge key={name} variant="secondary">{name}</Badge>
                                        ))
                                    ) : (
                                        <p className="text-sm text-muted-foreground">{t('caste.noNamesSelected')}</p>
                                    )}
                                </div>
                            </div>
                            <Select value={selectedCaste} onValueChange={handleCasteInputChange}>
                                <SelectTrigger>
                                    <SelectValue placeholder={t('caste.selectCasteToAssign')} />
                                </SelectTrigger>
                                <SelectContent>
                                    {casteOptions.map(option => (
                                        <SelectItem key={option.value} value={option.value}>{option.label}</SelectItem>
                                    ))}
                                </SelectContent>
                            </Select>
                            <Button onClick={handleSaveCastes} disabled={loading} className="w-full mt-4">
                                {loading ? <Loader2 className="w-4 h-4 mr-2 animate-spin" /> : <Save className="w-4 h-4 mr-2" />}
                                {t('caste.saveCastes')}
                            </Button>
                        </CardContent>
                    </Card>
                )}
            </div>
        </div>
    );
};

export default CasteAllocationView;
