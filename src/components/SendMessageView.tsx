import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { ArrowLeft } from "lucide-react";

interface SendMessageViewProps {
    onBack: () => void;
}

const SendMessageView = ({ onBack }: SendMessageViewProps) => {
    return (
        <div className="min-h-screen bg-background p-4">
            <div className="mb-6 flex items-center gap-4">
                <Button variant="ghost" size="icon" onClick={onBack}>
                    <ArrowLeft className="w-6 h-6" />
                </Button>
                <h1 className="text-2xl font-bold">Send Message</h1>
            </div>

            <Card>
                <CardHeader>
                    <CardTitle>Message Center</CardTitle>
                </CardHeader>
                <CardContent>
                    <p className="text-muted-foreground">Messaging feature is coming soon.</p>
                </CardContent>
            </Card>
        </div>
    );
};

export default SendMessageView;
