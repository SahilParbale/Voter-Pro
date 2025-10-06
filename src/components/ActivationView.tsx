import { useState } from 'react';
import { useClerk } from '@clerk/clerk-react';
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { toast } from '@/hooks/use-toast';
import { Shield, KeyRound, LogOut } from 'lucide-react';

interface ActivationViewProps {
  onActivate: () => void;
}

const ActivationView = ({ onActivate }: ActivationViewProps) => {
  const [activationKey, setActivationKey] = useState('');
  const [loading, setLoading] = useState(false);
  const { signOut } = useClerk();

  const validKeys = ['VOTE2024', 'ADMIN123'];

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);

    if (validKeys.includes(activationKey)) {
      toast({
        title: "Activation Successful",
        description: "Access granted.",
      });
      onActivate();
    } else {
      toast({
        title: "Invalid Activation Key",
        description: "Please enter a valid key to access the system.",
        variant: "destructive"
      });
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-background via-secondary to-background flex items-center justify-center p-4">
      <Card className="w-full max-w-md card-elevated">
        <CardHeader>
          <CardTitle className="flex items-center gap-2">
            <Shield className="w-6 h-6 text-primary" />
            System Activation Required
          </CardTitle>
          <CardDescription>
            Please enter your activation key to proceed to the dashboard.
          </CardDescription>
        </CardHeader>
        <form onSubmit={handleSubmit}>
          <CardContent className="space-y-4">
            <div className="space-y-2">
              <Label htmlFor="activationKey" className="flex items-center gap-2">
                <KeyRound className="w-4 h-4" />
                Activation Key
              </Label>
              <Input
                id="activationKey"
                type="password"
                placeholder="Enter your key"
                value={activationKey}
                onChange={(e) => setActivationKey(e.target.value)}
                required
              />
            </div>
          </CardContent>
          <CardFooter className="flex flex-col gap-4">
            <Button type="submit" className="w-full" disabled={loading}>
              {loading ? 'Verifying...' : 'Activate System'}
            </Button>
            <Button variant="outline" className="w-full" onClick={() => signOut()}>
              <LogOut className="w-4 h-4 mr-2" />
              Logout
            </Button>
          </CardFooter>
        </form>
      </Card>
    </div>
  );
};

export default ActivationView;