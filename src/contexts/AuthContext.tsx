import React, { createContext, useContext } from 'react';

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

const DEFAULT_OPEN_USER: User = {
    id: '',
    name: 'User',
    mobile_number: '',
    email: null,
    role: 'admin',
};

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
    const login = async () => {
        // Login bypassed: application is open to all users
    };

    const logout = () => {
        // Logout disabled: application is open to all users
    };

    return (
        <AuthContext.Provider value={{ user: DEFAULT_OPEN_USER, isLoading: false, login, logout }}>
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
