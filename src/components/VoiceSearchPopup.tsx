import React from 'react';
import { Mic } from 'lucide-react';
import { Card } from '@/components/ui/card';

interface VoiceSearchPopupProps {
  isOpen: boolean;
  transcript: string;
  onClose: () => void;
}

export const VoiceSearchPopup: React.FC<VoiceSearchPopupProps> = ({ isOpen, transcript, onClose }) => {
  if (!isOpen) return null;

  return (
    <div className="fixed inset-0 bg-black/60 flex items-center justify-center z-50" onClick={onClose}>
      <Card className="w-full max-w-md m-4 p-6 bg-background text-foreground" onClick={(e) => e.stopPropagation()}>
        <div className="flex flex-col items-center justify-center space-y-6">
          <div className="w-20 h-20 bg-red-500 rounded-full flex items-center justify-center animate-pulse">
            <Mic className="w-10 h-10 text-white" />
          </div>
          <p className="text-lg text-center min-h-[3em]">
            {transcript || 'Listening...'}
          </p>
        </div>
      </Card>
    </div>
  );
};

