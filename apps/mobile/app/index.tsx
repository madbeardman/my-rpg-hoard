import { ScrollView, StatusBar, StyleSheet, Text, useColorScheme } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import { appName, formatCollectionSize, version } from '@hoard/domain'

export default function Home() {
  const dark = useColorScheme() === 'dark'
  const ink = { color: dark ? '#faf5e8' : '#202e29' }
  const accent = { color: dark ? '#9ee6c7' : '#17634c' }
  return (
    <SafeAreaView style={[styles.screen, { backgroundColor: dark ? '#14221e' : '#faf7ef' }]}>
      <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} />
      <ScrollView contentContainerStyle={styles.group}>
        <Text style={[accent, styles.label]}>{__DEV__ ? 'Development' : 'Production'}</Text>
        <Text accessibilityRole="header" style={[ink, styles.heading]}>{appName}</Text>
        <Text style={[ink, styles.tagline]}>Your RPG collection. In your pocket.</Text>
        <Text style={[ink, styles.details]}>Version {version}  ·  {formatCollectionSize(0)}</Text>
      </ScrollView>
    </SafeAreaView>
  )
}

const styles = StyleSheet.create({
  screen: { flex: 1, justifyContent: 'center', paddingHorizontal: 28 },
  group: { flexGrow: 1, justifyContent: "center", gap: 12 },
  label: { fontWeight: '700', letterSpacing: 2, textTransform: 'uppercase' },
  heading: { fontSize: 38, fontWeight: 'bold' },
  tagline: { fontSize: 20 },
  details: { fontSize: 16, marginTop: 20 },
})
