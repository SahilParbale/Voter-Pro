import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Users, Search } from 'lucide-react';
import { useLanguage } from '@/contexts/LanguageContext';

interface FavourAllocationViewProps {
    onBack: () => void;
    onSelect: (option: string) => void;
}

const FavourAllocationView = ({ onBack, onSelect }: FavourAllocationViewProps) => {
    const { t } = useLanguage();

    const options = [
        {
            id: 'caste-favour',
            label: 'Caste Wise Favour Allocation',
            icon: Users,
            color: 'bg-blue-100 text-blue-600',
            description: 'Select castes and assign favour status to all voters in that caste.'
        },
        {
            id: 'search-favour',
            label: 'Search Candidate Favour Allocation',
            icon: Search,
            color: 'bg-green-100 text-green-600',
            description: 'Search for specific voters and assign favour status individually or in bulk.'
        }
    ];

    return (
        <div className="min-h-screen bg-background">
            <div className="bg-primary text-primary-foreground p-4">
                <div className="flex items-center gap-3">
                    <Button variant="ghost" size="sm" onClick={onBack} className="text-primary-foreground hover:bg-white/10">
                        <ArrowLeft className="w-4 h-4" />
                    </Button>
                    <h1 className="text-lg font-semibold">{t('reports.favourwise')} Allocation</h1>
                </div>
            </div>

            <div className="p-6 max-w-4xl mx-auto">
                <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                    {options.map((option) => {
                        const IconComponent = option.icon;
                        return (
                            <Card
                                key={option.id}
                                className="card-interactive group bg-white border-2 border-primary/20 hover:border-primary hover:shadow-lg transition-all duration-200 cursor-pointer"
                                onClick={() => onSelect(option.id)}
                            >
                                <div className="p-6 flex flex-col items-center text-center gap-4">
                                    <div className={`w-16 h-16 ${option.color} rounded-full flex items-center justify-center`}>
                                        <IconComponent className="w-8 h-8" />
                                    </div>
                                    <div>
                                        <h3 className="font-bold text-xl text-gray-800 mb-2">
                                            {option.label}
                                        </h3>
                                        <p className="text-muted-foreground text-sm">
                                            {option.description}
                                        </p>
                                    </div>
                                </div>
                            </Card>
                        );
                    })}
                </div>
            </div>
        </div>
    );
};

export default FavourAllocationView;
