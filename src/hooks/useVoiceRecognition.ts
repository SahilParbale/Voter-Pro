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

export const useVoiceRecognition = (options: UseVoiceRecognitionOptions = {}) => {
  const { onTranscript, onStart, onStop, lang = 'en-IN' } = options;
  const [isListening, setIsListening] = useState(false);
  const [isSupported, setIsSupported] = useState(false);
  const recognitionRef = useRef<SpeechRecognition | null>(null);
  const transcriptRef = useRef('');
  const isManualStopRef = useRef(false);
  const restartTimeoutRef = useRef<NodeJS.Timeout | null>(null);

  useEffect(() => {
    if (typeof window === 'undefined') return;

    const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SpeechRecognition) {
      setIsSupported(false);
      return;
    }

    setIsSupported(true);
    const recognition = new SpeechRecognition();
    
    // Configuration for better accuracy and continuous listening
    recognition.continuous = true; // Keep listening until manually stopped
    recognition.interimResults = true; // Show results as user speaks
    recognition.lang = lang || 'en-IN'; // Indian English for better name recognition
    recognition.maxAlternatives = 5; // Get multiple alternatives for better accuracy

    recognition.onstart = () => {
      setIsListening(true);
      isManualStopRef.current = false;
      onStart?.();
    };

    recognition.onend = () => {
      setIsListening(false);

      // If the stop was not manual (e.g., network error, 'no-speech' timeout), restart it.
      if (!isManualStopRef.current) {
        // Use a small timeout to prevent rapid-fire restarts
        restartTimeoutRef.current = setTimeout(() => {
          start();
        }, 100);
      } else {
        onStop?.();
      }
    };

    recognition.onerror = (event: any) => {
      setIsListening(false);
      const error = event.error;
      
      if (error === 'not-allowed' || error === 'service-not-allowed') {
        // Permission denied - don't auto-restart
        isManualStopRef.current = true;
        toast({
          title: 'Microphone Permission Denied',
          description: 'Please allow microphone access in your browser settings to use voice search.',
          variant: 'destructive',
        });
        onStop?.();
      } else if (error === 'no-speech') {
        // No speech detected. With continuous=true, this can sometimes cause onend to fire.
        // We don't need to do anything special here; the onend handler will restart it.
      } else if (error === 'aborted') {
        // Aborted (e.g., by calling stop()) - don't auto-restart
        isManualStopRef.current = true;
        onStop?.();
      } else {
        // Other errors - don't auto-restart
        isManualStopRef.current = true;
        console.error('Speech recognition error:', error);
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

      // With continuous mode, we get a stream of final results.
      // We update the ref with the latest final transcript.
      if (finalTranscript.trim()) {
        transcriptRef.current = finalTranscript.trim();
      }

      const fullTranscript = transcriptRef.current;
      if (fullTranscript && onTranscript) {
        onTranscript(fullTranscript);
      }
    };

    recognitionRef.current = recognition;

    return () => {
      // Clear timeout on cleanup
      if (restartTimeoutRef.current) {
        clearTimeout(restartTimeoutRef.current);
      }
      if (recognitionRef.current) {
        try {
          isManualStopRef.current = true;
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

    // Clear any pending restart
    if (restartTimeoutRef.current) {
      clearTimeout(restartTimeoutRef.current);
      restartTimeoutRef.current = null;
    }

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
    
    // Clear any pending restart
    if (restartTimeoutRef.current) {
      clearTimeout(restartTimeoutRef.current);
      restartTimeoutRef.current = null;
    }
    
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
