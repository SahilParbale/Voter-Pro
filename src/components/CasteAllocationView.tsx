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
    const casteOptions = [
        'Hindu', 'Muslim', 'Christian', 'Jain', 'Buddhist', 'Sikh', 'Brahmin', 'Parsi', 'Mali', 'SC/ST',
        'Kannada', 'Tamil', 'Telugu', 'Keralite', 'Gujarati', 'Marwadi', 'Bengali', 'UP/MP', 'Punjabi', 'Other'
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
        const fetchLastNames = async () => {
            try {
                setLoading(true);

                const voters = [];
                const pageSize = 1000;
                let page = 0;
                let hasMore = true;

                while (hasMore) {
                    const { data, error } = await supabase
                        .from('voters')
                        .select('*')
                        .range(page * pageSize, (page + 1) * pageSize - 1);

                    if (error) throw error;

                    if (data && data.length > 0) {
                        voters.push(...data);
                        page++;
                    } else {
                        hasMore = false;
                    }
                }

                const lastNameGroups: { [key: string]: { lastName: string; count: number } } = {};
                const firstNameGroups: { [key: string]: { firstName: string; count: number } } = {};

                voters.forEach((voter: any) => {
                    // Robust Last Name Extraction
                    let lastName = (voter.applicant_last_name || voter.applicant_last_name_l1 || '').trim();

                    // Fallback: Extract from full name if specific column is empty
                    if (!lastName) {
                        const fullName = (voter.applicant_full_name || voter.applicant_full_name_l1 || '').trim();
                        if (fullName) {
                            const parts = fullName.split(' ');
                            if (parts.length > 1) {
                                lastName = parts[parts.length - 1];
                            }
                        }
                    }

                    if (lastName) {
                        const key = lastName.toLowerCase();
                        if (!lastNameGroups[key]) {
                            lastNameGroups[key] = { lastName: lastName, count: 0 };
                        }
                        lastNameGroups[key].count++;
                    }

                    // Robust First Name Extraction
                    const fullName = (voter.applicant_full_name || voter.applicant_full_name_l1 || '').trim();
                    const firstName = fullName.split(' ')[0] || '';

                    if (firstName) {
                        const key = firstName.toLowerCase();
                        if (!firstNameGroups[key]) {
                            firstNameGroups[key] = { firstName: firstName, count: 0 };
                        }
                        firstNameGroups[key].count++;
                    }
                });

                // Sort by count descending (most frequent first)
                setLastNames(Object.values(lastNameGroups).sort((a, b) => b.count - a.count));
                setFirstNames(Object.values(firstNameGroups).sort((a, b) => b.count - a.count));
            } catch (err) {
                console.error('Failed to fetch last names:', err);
                toast({ title: 'Error', description: 'Could not load last names.', variant: 'destructive' });
            } finally {
                setLoading(false);
            }
        };

        fetchLastNames();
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
            toast({ title: 'No Caste Selected', description: 'Please select a caste to assign.', variant: 'destructive' });
            setLoading(false);
            return;
        }

        const updates = combinedSelectedNames.map((name) => {
            if (selectedLastNames.includes(name)) {
                return supabase
                    .from('voters')
                    .update({ caste: selectedCaste })
                    .or(`applicant_last_name.eq.${name},applicant_last_name_l1.eq.${name}`);
            } else if (selectedFirstNames.includes(name)) {
                return supabase
                    .from('voters')
                    .update({ caste: selectedCaste })
                    .or(`applicant_full_name.ilike.%${name}%,applicant_full_name_l1.ilike.%${name}%`);
            }
            return Promise.resolve({ error: null });
        });

        try {
            const results = await Promise.all(updates);
            const errors = results.filter((res: any) => res && res.error);
            if (errors.length > 0) {
                throw new Error(errors.map(e => e.error?.message).join('\n'));
            }
            toast({ title: 'Success', description: 'Caste information updated successfully.' });
            setSelectedFirstNames([]);
            setSelectedLastNames([]);
            setSelectedCaste('');
        } catch (error: any) {
            console.error('Failed to save castes:', error);
            toast({ title: 'Error', description: error.message || 'Failed to update castes.', variant: 'destructive' });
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
                        <CardTitle>Select Surnames (Last Names)</CardTitle>
                        <div className="relative pt-2">
                            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground z-10" />
                            <VoiceInput placeholder="Search last name..." value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} className="pl-10" />
                        </div>
                    </CardHeader>
                    <CardContent className="max-h-60 overflow-y-auto space-y-2">
                        {loading && lastNames.length === 0 ? <p>Loading...</p> :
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
                        <CardTitle>Select First Names</CardTitle>
                        <div className="relative pt-2">
                            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-4 h-4 text-muted-foreground z-10" />
                            <VoiceInput placeholder="Search first name..." value={firstNameSearchTerm} onChange={(e) => setFirstNameSearchTerm(e.target.value)} className="pl-10" />
                        </div>
                    </CardHeader>
                    <CardContent className="max-h-60 overflow-y-auto space-y-2">
                        {loading && firstNames.length === 0 ? <p>Loading...</p> :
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
                            <CardTitle>Assign Caste</CardTitle>
                        </CardHeader>
                        <CardContent className="space-y-4">
                            <div className="space-y-2">
                                <Label>Selected Names:</Label>
                                <div className="flex flex-wrap gap-2 rounded-md border p-2 min-h-[40px]">
                                    {combinedSelectedNames.length > 0 ? (
                                        combinedSelectedNames.map(name => (
                                            <Badge key={name} variant="secondary">{name}</Badge>
                                        ))
                                    ) : (
                                        <p className="text-sm text-muted-foreground">No names selected.</p>
                                    )}
                                </div>
                            </div>
                            <Select value={selectedCaste} onValueChange={handleCasteInputChange}>
                                <SelectTrigger>
                                    <SelectValue placeholder="Select caste to assign" />
                                </SelectTrigger>
                                <SelectContent>
                                    {casteOptions.map(option => (
                                        <SelectItem key={option} value={option}>{option}</SelectItem>
                                    ))}
                                </SelectContent>
                            </Select>
                            <Button onClick={handleSaveCastes} disabled={loading} className="w-full mt-4">
                                {loading ? <Loader2 className="w-4 h-4 mr-2 animate-spin" /> : <Save className="w-4 h-4 mr-2" />}
                                Save Castes
                            </Button>
                        </CardContent>
                    </Card>
                )}
            </div>
        </div>
    );
};

export default CasteAllocationView;
