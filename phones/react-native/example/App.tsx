import React from "react";
import { Button, SafeAreaView } from "react-native";
import { speak, stop } from "@kantiai/react-native-kanti-tts";

export default function App() {
  return (
    <SafeAreaView>
      <Button title="Speak" onPress={() => void speak("Your coffee is ready.")} />
      <Button title="Stop" onPress={() => void stop()} />
    </SafeAreaView>
  );
}
