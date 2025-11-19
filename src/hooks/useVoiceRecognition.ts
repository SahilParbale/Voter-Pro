import { useState, useEffect, useRef } from 'react';
import { toast } from '@/hooks/use-toast';

// Type declarations for Web Speech API
declare global {
  interface Window {
    SpeechRecognition: new () => SpeechRecognition;
    webkitSpeechRecognition: new () => SpeechRecognition;
  }
}

interface SpeechRecognition extends EventTarget {
  continuous: boolean;
  lang: string;
  interimResults: boolean;
  maxAlternatives: number;
  start(): void;
  stop(): void;
  abort(): void;
  onstart: ((this: SpeechRecognition, ev: Event) => any) | null;
  onend: ((this: SpeechRecognition, ev: Event) => any) | null;
  onerror: ((this: SpeechRecognition, ev: SpeechRecognitionErrorEvent) => any) | null;
  onresult: ((this: SpeechRecognition, ev: SpeechRecognitionEvent) => any) | null;
}

interface SpeechRecognitionEvent extends Event {
  resultIndex: number;
  results: SpeechRecognitionResultList;
}

interface SpeechRecognitionErrorEvent extends Event {
  error: string;
  message: string;
}

interface SpeechRecognitionResultList {
  length: number;
  item(index: number): SpeechRecognitionResult;
  [index: number]: SpeechRecognitionResult;
}

interface SpeechRecognitionResult {
  length: number;
  item(index: number): SpeechRecognitionAlternative;
  [index: number]: SpeechRecognitionAlternative;
  isFinal: boolean;
}

interface SpeechRecognitionAlternative {
  transcript: string;
  confidence: number;
}

interface UseVoiceRecognitionOptions {
  onTranscript?: (transcript: string) => void;
  onStart?: () => void;
  onStop?: () => void;
  lang?: string;
}

export const useVoiceRecognition = ({
  onTranscript,
  onStart,
  onStop,
  lang = 'en-US'
}: UseVoiceRecognitionOptions) => {
  const [isListening, setIsListening] = useState(false);
  const [isSupported, setIsSupported] = useState(false);
  const recognitionRef = useRef<SpeechRecognition | null>(null);
  const transcriptRef = useRef('');
  const isManualStopRef = useRef(false);

  useEffect(() => {
    if (typeof window === 'undefined') return;

    const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SpeechRecognition) {
      setIsSupported(false);
      return;
    }

    setIsSupported(true);
    const recognition = new SpeechRecognition();
    
    // Configuration for mobile compatibility and better reliability
    recognition.continuous = false; // Changed to false for mobile compatibility
    recognition.interimResults = false; // Changed to false for mobile stability
    recognition.lang = lang || 'en-US'; // Changed to en-US for broader mobile support
    recognition.maxAlternatives = 1; // Reduced for better performance

    recognition.onstart = () => {
      setIsListening(true);
      isManualStopRef.current = false;
      onStart?.();
    };

    recognition.onend = () => {
      setIsListening(false);
      
      // Auto-restart for continuous listening experience on mobile
      // Only restart if not manually stopped
      if (!isManualStopRef.current) {
        setTimeout(() => {
          if (recognitionRef.current && !isListening) {
            try {
              recognitionRef.current.start();
            } catch (error) {
              console.error('Failed to restart recognition:', error);
            }
          }
        }, 100);
      }
      
      onStop?.();
    };

    recognition.onerror = (event: any) => {
      setIsListening(false);
      const error = event.error;
      
      if (error === 'not-allowed' || error === 'service-not-allowed') {
        // Permission denied
        toast({
          title: 'Microphone Permission Denied',
          description: 'Please allow microphone access to use voice search.',
          variant: 'destructive',
        });
        onStop?.();
      } else if (error === 'no-speech') {
        // No speech detected
        onStop?.();
      } else if (error === 'aborted') {
        // Aborted (e.g., by calling stop())
        onStop?.();
      } else {
        // Other errors
        console.error('Speech recognition error:', error);
        toast({
          title: 'Voice Recognition Error',
          description: 'An error occurred during voice recognition.',
          variant: 'destructive',
        });
        onStop?.();
      }
    };

    recognition.onresult = (event: any) => {
      let finalTranscript = '';

      for (let i = event.resultIndex; i < event.results.length; i++) {
        const result = event.results[i];
        const transcript = result[0]?.transcript || '';

        if (result.isFinal) {
          finalTranscript += transcript + ' ';
        }
      }

      // Update the ref with the latest transcript
      if (finalTranscript.trim()) {
        transcriptRef.current = (transcriptRef.current + ' ' + finalTranscript).trim();
      }

      const fullTranscript = transcriptRef.current;
      if (fullTranscript && onTranscript) {
        onTranscript(fullTranscript);
      }
    };

    recognitionRef.current = recognition;

    return () => {
      if (recognitionRef.current) {
        try {
          recognitionRef.current.stop();
        } catch (e) {
          // Ignore errors during cleanup
        }
      }
    };
  }, [lang, onTranscript, onStart, onStop]);

  const start = () => {
    if (!recognitionRef.current) {
      toast({
        title: 'Voice Not Supported',
        description: 'Speech recognition is not supported in this browser.',
        variant: 'destructive',
      });
      return;
    }

    // If already listening, don't start again
    if (isListening) return;

    transcriptRef.current = '';
    isManualStopRef.current = false;
    
    try {
      recognitionRef.current.start();
    } catch (error: any) {
      if (error.name === 'InvalidStateError') {
        // Already running or in invalid state - try to stop and restart
        try {
          recognitionRef.current.stop();
          setTimeout(() => {
            if (recognitionRef.current && !isListening) {
              try {
                recognitionRef.current.start();
              } catch (e: any) {
                console.error('Failed to restart recognition:', e);
                toast({
                  title: 'Voice Error',
                  description: 'Could not start voice recognition. Please try again.',
                  variant: 'destructive',
                });
              }
            }
          }, 200);
        } catch (stopError) {
          console.error('Error stopping recognition:', stopError);
        }
        return;
      }
      console.error('Failed to start voice recognition:', error);
      toast({
        title: 'Voice Error',
        description: 'Could not start voice recognition. Please check microphone permissions.',
        variant: 'destructive',
      });
    }
  };

  const stop = () => {
    if (!recognitionRef.current) return;
    
    // Mark as manual stop to prevent auto-restart
    isManualStopRef.current = true;
    
    try {
      recognitionRef.current.stop();
    } catch (error) {
      console.error('Failed to stop voice recognition:', error);
    }
  };

  return {
    isListening,
    isSupported,
    start,
    stop,
  };
};
