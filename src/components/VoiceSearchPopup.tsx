import React from 'react';
import { Mic, X } from 'lucide-react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';

interface VoiceSearchPopupProps {
  isOpen: boolean;
  transcript: string;
  isListening: boolean;
  onClose: () => void;
}

export const VoiceSearchPopup: React.FC<VoiceSearchPopupProps & { onRetry?: () => void }> = ({
  isOpen,
  transcript,
  isListening,
  onClose,
  onRetry
}) => {
  if (!isOpen) return null;

  return (
    <div
      className="fixed inset-0 bg-black/70 flex items-center justify-center z-[100]"
      onClick={onClose}
    >
      <Card
        className="w-full max-w-lg m-4 bg-white dark:bg-gray-900 shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Close Button */}
        <div className="flex justify-end p-2">
          <Button
            variant="ghost"
            size="icon"
            onClick={onClose}
            className="h-8 w-8 rounded-full"
          >
            <X className="h-4 w-4" />
          </Button>
        </div>

        {/* Main Content */}
        <div className="flex flex-col items-center justify-center px-6 pb-8 pt-2">
          {/* Microphone Icon */}
          <div
            className={`relative mb-8 ${!isListening ? 'cursor-pointer hover:scale-105 transition-transform' : ''}`}
            onClick={() => !isListening && onRetry?.()}
          >
            {/* Outer pulsing ring */}
            {isListening && (
              <>
                <div className="absolute inset-0 bg-blue-500 rounded-full animate-ping opacity-20"></div>
                <div className="absolute inset-0 bg-blue-500 rounded-full animate-pulse opacity-30"></div>
              </>
            )}
            {/* Mic circle */}
            <div className={`relative w-24 h-24 rounded-full flex items-center justify-center transition-all duration-300 ${isListening
                ? 'bg-blue-600 shadow-lg shadow-blue-500/50'
                : 'bg-gray-400 hover:bg-gray-500'
              }`}>
              <Mic className={`w-12 h-12 text-white ${isListening ? 'animate-pulse' : ''}`} />
            </div>
          </div>

          {/* Status Text */}
          <h2
            className={`text-xl font-semibold text-gray-800 dark:text-gray-200 mb-6 ${!isListening ? 'cursor-pointer underline decoration-dotted underline-offset-4' : ''}`}
            onClick={() => !isListening && onRetry?.()}
          >
            {isListening ? 'Listening...' : 'Click to start'}
          </h2>

          {/* Transcript Display */}
          <div className="w-full min-h-[100px] max-h-[200px] overflow-y-auto">
            <div className="text-center">
              {transcript ? (
                <p className="text-2xl font-medium text-gray-900 dark:text-gray-100 leading-relaxed">
                  {transcript}
                </p>
              ) : (
                <p className="text-lg text-gray-500 dark:text-gray-400 italic">
                  Try saying something...
                </p>
              )}
            </div>
          </div>

          {/* Helper Text */}
          <div className="mt-6 text-center">
            <p className="text-sm text-gray-600 dark:text-gray-400">
              {isListening
                ? 'Speak clearly into your microphone'
                : 'Tap the microphone to try again'
              }
            </p>
          </div>

          {/* Google-like branding */}
          <div className="mt-4 flex items-center gap-2 text-gray-500">
            <span className="text-2xl font-normal" style={{ fontFamily: 'Product Sans, sans-serif' }}>
              <span style={{ color: '#4285F4' }}>G</span>
              <span style={{ color: '#EA4335' }}>o</span>
              <span style={{ color: '#FBBC04' }}>o</span>
              <span style={{ color: '#4285F4' }}>g</span>
              <span style={{ color: '#34A853' }}>l</span>
              <span style={{ color: '#EA4335' }}>e</span>
            </span>
          </div>
        </div>
      </Card>
    </div>
  );
};

