import { useState, useEffect } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Search, Building } from 'lucide-react';
import { supabase } from "@/integrations/supabase/client";
import { useLanguage } from '@/contexts/LanguageContext';

interface HouseNumberWiseViewProps {
  onBack: () => void;
  onHouseNumberSelect: (houseNumber: string, voters: any[]) => void;
}

const HouseNumberWiseView = ({ onBack, onHouseNumberSelect }: HouseNumberWiseViewProps) => {
  const { t } = useLanguage();
  const [searchTerm, setSearchTerm] = useState('');
  const [houseNumbers, setHouseNumbers] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [allVoters, setAllVoters] = useState<any[]>([]);

  useEffect(() => {
    const fetchHouseNumbers = async () => {
      try {
        setLoading(true);
        
        const allVoters = [];
        const pageSize = 1000;
        let page = 0;
        let hasMore = true;

        while(hasMore) {
          const { data, error } = await supabase
            .from('voters')
            .select('*')
            .range(page * pageSize, (page + 1) * pageSize - 1);

          if (error) throw error;

          if (data && data.length > 0) {
            allVoters.push(...data);
            page++;
          } else {
            hasMore = false;
          }
        }

        // Group by house number using the house_number column
        const houseNumberGroups: { [key: string]: { id: string; houseNumber: string; address: string; count: number } } = {};
        allVoters.forEach((voter: any) => {
          // Use the house_number column directly from database
          const houseNumber = voter.house_number || '';
          const address = voter.v_address || voter.v_address_l1 || '';
          
          if (houseNumber && houseNumber.trim()) {
            const key = houseNumber.toLowerCase().trim();
            
            if (!houseNumberGroups[key]) {
              houseNumberGroups[key] = { 
                id: houseNumber, 
                houseNumber: houseNumber, 
                address: address,
                count: 0 
              };
            }
            houseNumberGroups[key].count++;
          } else {
            // Group voters without house numbers under "Others" category
            const othersKey = 'others';
            if (!houseNumberGroups[othersKey]) {
              houseNumberGroups[othersKey] = { 
                id: 'Others', 
                houseNumber: 'Others', 
                address: 'Voters without house numbers',
                count: 0 
              };
            }
            houseNumberGroups[othersKey].count++;
          }
        });

        const sortedHouseNumbers = Object.values(houseNumberGroups).sort((a: any, b: any) => {
          // "Others" category should always appear at the end
          if (a.houseNumber === 'Others') return 1;
          if (b.houseNumber === 'Others') return -1;
          
          // Sort by house number numerically if possible, otherwise alphabetically
          const aNum = parseInt(a.houseNumber);
          const bNum = parseInt(b.houseNumber);
          
          if (!isNaN(aNum) && !isNaN(bNum)) {
            return aNum - bNum;
          }
          return a.houseNumber.localeCompare(b.houseNumber);
        });

        console.log('Total voters fetched:', allVoters.length);
        console.log('House numbers found:', sortedHouseNumbers.length);
        console.log('Sample house numbers:', sortedHouseNumbers.slice(0, 5));
        console.log('Sample addresses:', allVoters.slice(0, 5).map(v => v.v_address));
        
        setHouseNumbers(sortedHouseNumbers);
      } catch (err) {
        console.error('Failed to fetch house numbers:', err);
      } finally {
        setLoading(false);
      }
    };

    fetchHouseNumbers();
  }, []);

  const filteredHouseNumbers = houseNumbers.filter(house =>
    house.houseNumber.toLowerCase().includes(searchTerm.toLowerCase()) ||
    house.address.toLowerCase().includes(searchTerm.toLowerCase())
  );

  const handleHouseNumberClick = async (house: any) => {
    try {
      setLoading(true);
      const allHouseVoters = [];
      const pageSize = 1000;
      let page = 0;
      let hasMore = true;

      if (house.houseNumber === 'Others') {
        // For "Others" category, fetch all voters without house numbers
        while(hasMore) {
          const { data, error } = await supabase
            .from('voters')
            .select('*')
            .or('house_number.is.null,house_number.eq.')
            .range(page * pageSize, (page + 1) * pageSize - 1);

          if (error) throw error;

          if (data && data.length > 0) {
            allHouseVoters.push(...data);
            page++;
          } else {
            hasMore = false;
          }
        }
      } else {
        // For regular house numbers, filter by house_number column
        while(hasMore) {
          const { data, error } = await supabase
            .from('voters')
            .select('*')
            .eq('house_number', house.houseNumber)
            .range(page * pageSize, (page + 1) * pageSize - 1);

          if (error) throw error;

          if (data && data.length > 0) {
            allHouseVoters.push(...data);
            page++;
          } else {
            hasMore = false;
          }
        }
      }
      onHouseNumberSelect(house.houseNumber, allHouseVoters);
    } catch (err) {
      console.error('Failed to fetch voters for house number:', err);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-background">
      {/* Header */}
      <div className="bg-primary text-white p-4 border-b border-primary-dark">
        <div className="flex items-center gap-3 mb-4">
          <Button
            variant="ghost"
            size="icon"
            onClick={onBack}
            className="text-white hover:bg-white/20"
          >
            <ArrowLeft className="w-5 h-5" />
          </Button>
          <div className="flex items-center gap-2">
            <Building className="w-6 h-6" />
            <div>
              <h1 className="text-xl font-bold">House Number Wise</h1>
              <p className="text-white/80 text-sm">View voters by house number</p>
            </div>
          </div>
        </div>

        {/* Search Bar */}
        <div className="relative">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-white/60" />
          <Input
            type="text"
            placeholder="Search house number or address..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            className="w-full pl-10 h-10 bg-white/10 border-white/20 text-white placeholder:text-white/60 focus:bg-white/20"
          />
        </div>
      </div>

      <div className="p-4">
        <div className="text-sm text-muted-foreground mb-4">
          Total: {filteredHouseNumbers.length} house numbers
        </div>

        {loading ? (
          <div className="flex items-center justify-center py-8">
            <div className="w-8 h-8 border-4 border-primary border-t-transparent rounded-full animate-spin"></div>
          </div>
        ) : (
          <div className="space-y-3">
            {filteredHouseNumbers.map((house, index) => (
              <Card
                key={house.id}
                className="card-elevated p-4 border-border cursor-pointer hover:shadow-lg transition-shadow"
                onClick={() => handleHouseNumberClick(house)}
              >
                <div className="flex items-center justify-between">
                  <div className="flex-1">
                    <div className="flex items-center gap-2 mb-1">
                      <span className="font-bold text-lg">{index + 1}</span>
                      <span className="text-sm text-muted-foreground">
                        House No: {house.houseNumber}
                      </span>
                    </div>
                    <p className="text-sm text-muted-foreground">{house.address}</p>
                  </div>
                  <div className="text-right">
                    <span className="text-lg font-bold text-primary">{house.count}</span>
                    <p className="text-xs text-muted-foreground">voters</p>
                  </div>
                </div>
              </Card>
            ))}
          </div>
        )}

        {filteredHouseNumbers.length === 0 && !loading && (
          <div className="text-center py-8">
            <Building className="w-12 h-12 text-muted-foreground mx-auto mb-4" />
            <p className="text-muted-foreground">No house numbers found</p>
            <p className="text-xs text-muted-foreground mt-2">
              Check console for debugging information
            </p>
          </div>
        )}
      </div>
    </div>
  );
};

export default HouseNumberWiseView;
