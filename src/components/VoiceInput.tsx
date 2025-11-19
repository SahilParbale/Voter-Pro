import React, { useState, useEffect } from 'react';
import { Input } from '@/components/ui/input';
import { Mic } from 'lucide-react';
import { useVoiceRecognition } from '@/hooks/useVoiceRecognition';
import { VoiceSearchPopup } from '@/components/VoiceSearchPopup';
import { cn } from '@/lib/utils';

interface VoiceInputProps extends React.InputHTMLAttributes<HTMLInputElement> {
    onVoiceInput?: (transcript: string) => void;
    wrapperClassName?: string;
}

export const VoiceInput = React.forwardRef<HTMLInputElement, VoiceInputProps>(
    ({ className, wrapperClassName, value, onChange, onVoiceInput, ...props }, ref) => {
        const [showVoicePopup, setShowVoicePopup] = useState(false);
        const [voiceTranscript, setVoiceTranscript] = useState('');

        const { isListening, isSupported, start, stop } = useVoiceRecognition({
            onTranscript: (transcript) => {
                setVoiceTranscript(transcript);
                // Create a synthetic event to update the input
                if (onChange) {
                    const event = {
                        target: { value: transcript },
                        currentTarget: { value: transcript }
                    } as React.ChangeEvent<HTMLInputElement>;
                    onChange(event);
                }
                onVoiceInput?.(transcript);
            },
            onStart: () => {
                setShowVoicePopup(true);
                setVoiceTranscript('');
            },
            onStop: () => {
                // Auto-close popup after a short delay when user stops speaking
                // Note: The hook handles the "instant off" loop internally now, so this is safe
                setTimeout(() => {
                    setShowVoicePopup(false);
                }, 1500);
            },
            lang: 'en-IN',
        });

        const handleVoiceStart = async () => {
            try {
                const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
                stream.getTracks().forEach(track => track.stop());
                start();
            } catch (error) {
                console.error('Microphone permission error:', error);
                // Toast handling is done inside the hook
            }
        };

        const handleVoiceStop = () => {
            stop();
            setShowVoicePopup(false);
            setVoiceTranscript('');
        };

        return (
            <div className={cn("relative w-full", wrapperClassName)}>
                <Input
                    ref={ref}
                    value={value}
                    onChange={onChange}
                    className={cn("pr-10", className)}
                    {...props}
                />
                {isSupported && (
                    <button
                        type="button"
                        onClick={handleVoiceStart}
                        className="absolute right-3 top-1/2 -translate-y-1/2 text-gray-500 hover:text-blue-600 transition-colors"
                        title="Voice Search"
                    >
                        <Mic className="h-5 w-5" />
                    </button>
                )}

                {showVoicePopup && (
                    <VoiceSearchPopup
                        isOpen={showVoicePopup}
                        transcript={voiceTranscript}
                        isListening={isListening}
                        onClose={handleVoiceStop}
                        onRetry={start}
                    />
                )}
            </div>
        );
    }
);

VoiceInput.displayName = 'VoiceInput';
