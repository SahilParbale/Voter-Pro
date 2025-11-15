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
    
    // Configuration for better accuracy and auto-stop
    recognition.continuous = false; // Stop after user finishes speaking (not continuous)
    recognition.interimResults = true; // Show results as user speaks
    recognition.lang = lang || 'en-IN'; // Indian English for better name recognition
    recognition.maxAlternatives = 5; // Get multiple alternatives for better accuracy

    recognition.onstart = () => {
      setIsListening(true);
      transcriptRef.current = '';
      isManualStopRef.current = false;
      onStart?.();
    };

    recognition.onend = () => {
      setIsListening(false);
      
      // Since continuous = false, recognition stops automatically after user finishes speaking
      // Call onStop to notify that recognition has ended
      isManualStopRef.current = false;
      onStop?.();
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
        // No speech detected - this is normal, allow auto-restart
        // Don't set isManualStopRef, so onend will auto-restart
        // Don't call onStop
      } else if (error === 'aborted') {
        // Aborted - don't auto-restart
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
      let interimTranscript = '';
      let finalTranscript = '';
      let bestTranscript = '';

      for (let i = event.resultIndex; i < event.results.length; i++) {
        const result = event.results[i];
        
        // Try to get the best transcript from alternatives
        let bestAlternative = result[0];
        let highestConfidence = result[0]?.confidence || 0;
        
        // Check all alternatives to find the one with highest confidence
        for (let j = 0; j < result.length; j++) {
          const alt = result[j];
          if (alt && alt.confidence > highestConfidence) {
            highestConfidence = alt.confidence;
            bestAlternative = alt;
          }
        }
        
        const transcript = bestAlternative?.transcript || result[0]?.transcript || '';
        
        if (result.isFinal) {
          finalTranscript += transcript + ' ';
          // Store the best final transcript
          bestTranscript += transcript + ' ';
        } else {
          interimTranscript += transcript;
        }
      }

      // Update accumulated transcript with final results
      if (finalTranscript) {
        transcriptRef.current += finalTranscript;
      }

      // Send transcript for real-time display
      // If we have final results, use the accumulated final + interim
      // Otherwise, use interim only
      let fullTranscript = '';
      if (transcriptRef.current.trim()) {
        fullTranscript = (transcriptRef.current.trim() + ' ' + interimTranscript.trim()).trim();
      } else {
        fullTranscript = interimTranscript.trim();
      }
      
      // If we have final transcript with best alternatives, prefer that
      if (bestTranscript.trim() && finalTranscript) {
        fullTranscript = bestTranscript.trim();
      }
      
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
    
    transcriptRef.current = '';
  };

  return {
    isListening,
    isSupported,
    start,
    stop,
  };
};
