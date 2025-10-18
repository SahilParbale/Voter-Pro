import { useState } from 'react';
import { Card } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { toast } from '@/hooks/use-toast';
import { Vote, Shield, Users, CheckCircle } from 'lucide-react';

interface LoginProps {
  onLogin: (userData: { name: string; mobile: string; email?: string }) => void;
}

const Login = ({ onLogin }: LoginProps) => {
  const [formData, setFormData] = useState({
    activationKey: '',
    name: '',
    mobile: '',
    email: ''
  });

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    
    // Simple activation key validation (demo)
    if (formData.activationKey !== 'VOTE2024' && formData.activationKey !== 'ADMIN123') {
      toast({
        title: "Invalid Activation Key",
        description: "Please enter a valid activation key to access the system.",
        variant: "destructive"
      });
      return;
    }

    if (!formData.name || !formData.mobile) {
      toast({
        title: "Missing Information",
        description: "Please fill in all required fields.",
        variant: "destructive"
      });
      return;
    }

    // Store user data and login
    onLogin({
      name: formData.name,
      mobile: formData.mobile,
      email: formData.email
    });

    toast({
      title: "Login Successful",
      description: `Welcome, ${formData.name}!`,
      variant: "default"
    });
  };

  return (
    <div className="min-h-screen bg-secondary flex items-center justify-center p-4">
      <div className="w-full max-w-md">
        {/* Header - Government Style */}
        <div className="text-center mb-6">
          <div className="inline-flex items-center justify-center w-16 h-16 bg-primary mb-4">
            <Vote className="w-8 h-8 text-white" />
          </div>
          <h1 className="text-2xl font-bold text-foreground mb-1">Voter Management System</h1>
          <p className="text-sm text-muted-foreground">Electoral Data Access Portal</p>
        </div>

        {/* Login Card - Flat Government Style */}
        <Card className="border bg-white">
          <div className="border-l-4 border-l-primary p-6">
            <h2 className="text-lg font-semibold mb-4 text-foreground">System Login</h2>
            <form onSubmit={handleSubmit} className="space-y-4">
              <div className="space-y-1.5">
                <Label htmlFor="activationKey" className="text-sm font-medium">
                  Activation Key *
                </Label>
                <Input
                  id="activationKey"
                  type="password"
                  placeholder="Enter activation key"
                  value={formData.activationKey}
                  onChange={(e) => setFormData({ ...formData, activationKey: e.target.value })}
                  required
                />
                <p className="text-xs text-muted-foreground">Demo: VOTE2024 or ADMIN123</p>
              </div>

              <div className="space-y-1.5">
                <Label htmlFor="name" className="text-sm font-medium">
                  Full Name *
                </Label>
                <Input
                  id="name"
                  type="text"
                  placeholder="Enter your full name"
                  value={formData.name}
                  onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                  required
                />
              </div>

              <div className="space-y-1.5">
                <Label htmlFor="mobile" className="text-sm font-medium">Mobile Number *</Label>
                <Input
                  id="mobile"
                  type="tel"
                  placeholder="Enter mobile number"
                  value={formData.mobile}
                  onChange={(e) => setFormData({ ...formData, mobile: e.target.value })}
                  required
                />
              </div>

              <div className="space-y-1.5">
                <Label htmlFor="email" className="text-sm font-medium">Email (Optional)</Label>
                <Input
                  id="email"
                  type="email"
                  placeholder="Enter email address"
                  value={formData.email}
                  onChange={(e) => setFormData({ ...formData, email: e.target.value })}
                />
              </div>

              <Button 
                type="submit" 
                className="w-full h-11 text-sm font-medium mt-6"
              >
                Login to System
              </Button>
            </form>
          </div>
        </Card>

        {/* Footer - Government Style */}
        <div className="text-center mt-4 text-xs text-muted-foreground">
          <p>Government of India | Electoral Commission</p>
        </div>
      </div>
    </div>
  );
};

export default Login;