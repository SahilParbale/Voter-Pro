import { lazy, Suspense } from 'react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogFooter } from '@/components/ui/dialog';

const SearchView = lazy(() => import('@/components/SearchView'));

interface AddFamilyMemberModalProps {
  isOpen: boolean;
  onClose: () => void;
  onAddMembers: (selectedVoters: any[]) => void;
}

const LoadingFallback = () => (
  <div className="flex items-center justify-center h-full">
    <div className="w-8 h-8 border-4 border-primary border-t-transparent rounded-full animate-spin"></div>
  </div>
);

export const AddFamilyMemberModal = ({ isOpen, onClose, onAddMembers }: AddFamilyMemberModalProps) => {
  return (
    <Dialog open={isOpen} onOpenChange={onClose}>
      <DialogContent className="max-w-4xl h-[90vh] flex flex-col">
        <DialogHeader>
          <DialogTitle>Add Family Member</DialogTitle>
        </DialogHeader>
        <div className="flex-grow overflow-y-auto">
          <Suspense fallback={<LoadingFallback />}>
            <SearchView
              searchType="add-family-member"
              onBack={() => {}}
              onVoterSelect={(voters) => {
                onAddMembers(voters);
                onClose();
              }}
            />
          </Suspense>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={onClose}>Cancel</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
};