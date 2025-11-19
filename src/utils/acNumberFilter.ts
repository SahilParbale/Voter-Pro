import { useState, useEffect, ReactNode } from 'react';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';

interface AcNumberFilterProps {
  onAcNumberChange: (value: string) => void;
  selectedAcNo: string;
  acNumbers: string[];
  className?: string;
}

export const AcNumberFilter = ({
  onAcNumberChange,
  selectedAcNo,
  acNumbers,
  className = ''
}: AcNumberFilterProps) => {
  return (
    <div className={`w-full ${className}`}>
      <Select value={selectedAcNo} onValueChange={onAcNumberChange}>
        <SelectTrigger className="w-full bg-white/10 border-white/20 text-primary-foreground">
          <SelectValue placeholder="All AC Numbers" />
        </SelectTrigger>
        <SelectContent className="max-h-60 overflow-y-auto">
          <SelectItem value="all">All AC Numbers</SelectItem>
          {acNumbers && acNumbers.length > 0 ? (
            acNumbers.map((acNo: string) => (
              <SelectItem key={acNo} value={acNo}>
                AC {acNo}
              </SelectItem>
            ))
          ) : (
            <div className="px-3 py-2 text-sm text-muted-foreground">
              No AC numbers found
            </div>
          )}
        </SelectContent>
      </Select>
    </div>
  );
};

export const useAcNumberFilter = (allVoters: any[] = []) => {
  const [acNumbers, setAcNumbers] = useState<string[]>([]);
  const [selectedAcNo, setSelectedAcNo] = useState('all');

  // Extract AC numbers from voters data
  useEffect(() => {
    if (!allVoters || allVoters.length === 0) return;
    
    try {
      const uniqueAcNumbers = Array.from(
        new Set(
          allVoters
            .map((voter: any) => voter.part_no?.toString()?.trim())
            .filter((acNo: string | undefined): acNo is string => !!acNo)
        )
      ).sort((a: string, b: string) => a.localeCompare(b, undefined, { numeric: true }));
      
      setAcNumbers(uniqueAcNumbers);
    } catch (error) {
      console.error('Error extracting AC numbers:', error);
    }
  }, [allVoters]);

  // Filter function to be used in components
  const filterByAcNumber = (items: any[], getAcNumber: (item: any) => string) => {
    if (selectedAcNo === 'all') return items;
    return items.filter(item => {
      const itemAcNo = getAcNumber(item);
      return itemAcNo === selectedAcNo;
    });
  };

  return {
    acNumbers,
    selectedAcNo,
    setSelectedAcNo,
    filterByAcNumber,
    AcNumberFilter: (props: Omit<AcNumberFilterProps, 'selectedAcNo' | 'acNumbers' | 'onAcNumberChange'>) => (
      <AcNumberFilter
        {...props}
        selectedAcNo={selectedAcNo}
        acNumbers={acNumbers}
        onAcNumberChange={setSelectedAcNo}
      />
    )
  };
};

export default AcNumberFilter;
