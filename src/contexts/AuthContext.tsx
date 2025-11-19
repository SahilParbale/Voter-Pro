import React, { createContext, useContext, useState, useEffect } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { toast } from '@/hooks/use-toast';

interface User {
    id: string;
    name: string;
    mobile_number: string;
    email?: string | null;
    role?: string;
}

interface AuthContextType {
    user: User | null;
    isLoading: boolean;
    login: (name: string, mobile: string, email: string, activationKey: string) => Promise<void>;
    logout: () => void;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
    const [user, setUser] = useState<User | null>(null);
    const [isLoading, setIsLoading] = useState(true);

    useEffect(() => {
        // Check for stored session on mount
        const storedUser = localStorage.getItem('voter_connect_user');
        if (storedUser) {
            try {
                setUser(JSON.parse(storedUser));
            } catch (e) {
                console.error('Failed to parse stored user', e);
                localStorage.removeItem('voter_connect_user');
            }
        }
        setIsLoading(false);
    }, []);

    const login = async (name: string, mobile: string, email: string, activationKey: string) => {
        setIsLoading(true);
        try {
            // 1. Validate Activation Key
            if (activationKey !== 'ADMIN123') {
                throw new Error('Invalid Activation Key');
            }

            // 2. Check if user exists
            const { data: existingUser, error: fetchError } = await supabase
                .from('admins')
                .select('*')
                .eq('mobile_number', mobile)
                .maybeSingle();

            if (fetchError) {
                throw new Error(fetchError.message);
            }

            let data;
            let error;

            if (existingUser) {
                // Update existing user
                const { data: updatedData, error: updateError } = await supabase
                    .from('admins')
                    .update({
                        name: name,
                        email: email,
                        activation_key: activationKey,
                        last_login: new Date().toISOString()
                    })
                    .eq('id', existingUser.id)
                    .select()
                    .single();

                data = updatedData;
                error = updateError;
            } else {
                // Insert new user
                const { data: newData, error: insertError } = await supabase
                    .from('admins')
                    .insert([{
                        mobile_number: mobile,
                        name: name,
                        email: email,
                        activation_key: activationKey,
                        last_login: new Date().toISOString()
                    }])
                    .select()
                    .single();

                data = newData;
                error = insertError;
            }

            if (error) {
                console.error('Supabase login/registration error:', error);
                throw new Error(error.message);
            }

            if (!data) {
                throw new Error('Failed to register/login user');
            }

            const userData: User = {
                id: data.id,
                name: data.name,
                mobile_number: data.mobile_number,
                email: data.email,
                role: 'admin'
            };

            setUser(userData);
            localStorage.setItem('voter_connect_user', JSON.stringify(userData));

            toast({
                title: 'Welcome!',
                description: `Logged in as ${userData.name}`,
            });
        } catch (error: any) {
            console.error('Login error:', error);
            toast({
                title: 'Login Failed',
                description: error.message || 'Please check your credentials',
                variant: 'destructive',
            });
            throw error;
        } finally {
            setIsLoading(false);
        }
    };

    const logout = () => {
        setUser(null);
        localStorage.removeItem('voter_connect_user');
        toast({
            title: 'Logged out',
            description: 'You have been successfully logged out',
        });
    };

    return (
        <AuthContext.Provider value={{ user, isLoading, login, logout }}>
            {children}
        </AuthContext.Provider>
    );
};

export const useAuth = () => {
    const context = useContext(AuthContext);
    if (context === undefined) {
        throw new Error('useAuth must be used within an AuthProvider');
    }
    return context;
};
