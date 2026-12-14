cat << 'EOF' > app/src/main/res/drawable/ic_launcher_bg.xml
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#0B132B" android:pathData="M0,0h108v108h-108z" />
</vector>
EOF

cat << 'EOF' > app/src/main/res/drawable/ic_launcher_fg.xml
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#38BDF8" android:pathData="M54,26C38.54,26 26,38.54 26,54c0,15.46 12.54,28 28,28s28,-12.54 28,-28C82,38.54 69.46,26 54,26zM54,76c-12.15,0 -22,-9.85 -22,-22s9.85,-22 22,-22 22,9.85 22,22S66.15,76 54,76z" />
    <path android:fillColor="#22D3EE" android:pathData="M43,48h4v12h-4zM50,41h4v26h-4zM57,45h4v18h-4zM64,50h4v8h-4z" />
</vector>
EOF

cat << 'EOF' > app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_bg" />
    <foreground android:drawable="@drawable/ic_launcher_fg" />
</adaptive-icon>
EOF

cat << 'EOF' > app/src/main/res/drawable/pill_bg.xml
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android">
    <solid android:color="#E60F172A" />
    <corners android:radius="22dp" />
    <stroke android:width="1.5dp" android:color="#38BDF8" />
</shape>
EOF

cat << 'EOF' > app/src/main/res/drawable/card_bg.xml
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android">
    <solid android:color="#1E293B" />
    <corners android:radius="18dp" />
    <stroke android:width="1dp" android:color="#334155" />
</shape>
EOF

cat << 'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:background="#0B132B" android:padding="20dp">
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="vertical">
        <TextView android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="Udemy Voice Live" android:textColor="#38BDF8" android:textSize="26sp" android:textStyle="bold" android:layout_marginTop="12dp" />
        <TextView android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="Course video ko direct Hindi ya Tamil voice mein suniye" android:textColor="#94A3B8" android:textSize="14sp" android:layout_marginTop="4dp" android:layout_marginBottom="20dp" />
        <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
            android:background="@drawable/card_bg" android:orientation="vertical" android:padding="16dp" android:layout_marginBottom="16dp">
            <TextView android:layout_width="wrap_content" android:layout_height="wrap_content"
                android:text="1. Gemini API Key" android:textColor="#E2E8F0" android:textStyle="bold" android:textSize="14sp" />
            <EditText android:id="@+id/etApiKey" android:layout_width="match_parent" android:layout_height="48dp"
                android:layout_marginTop="8dp" android:background="#0F172A" android:hint="AIzaSy... yahan paste karein"
                android:inputType="textPassword" android:paddingHorizontal="12dp" android:textColor="#FFFFFF" android:textColorHint="#64748B" android:textSize="14sp" />
        </LinearLayout>
        <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
            android:background="@drawable/card_bg" android:orientation="vertical" android:padding="16dp" android:layout_marginBottom="20dp">
            <TextView android:layout_width="wrap_content" android:layout_height="wrap_content"
                android:text="2. Voice Language Chunein" android:textColor="#E2E8F0" android:textStyle="bold" android:textSize="14sp" />
            <RadioGroup android:id="@+id/rgLang" android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal" android:layout_marginTop="10dp">
                <RadioButton android:id="@+id/rbHindi" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:checked="true" android:text="Hindi Voice" android:textColor="#FFFFFF" android:buttonTint="#38BDF8" />
                <RadioButton android:id="@+id/rbTamil" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:text="Tamil Voice" android:textColor="#FFFFFF" android:buttonTint="#38BDF8" />
            </RadioGroup>
        </LinearLayout>
        <Button android:id="@+id/btnStart" android:layout_width="match_parent" android:layout_height="56dp"
            android:backgroundTint="#0284C7" android:text="Start Live Voice Translator" android:textAllCaps="false" android:textColor="#FFFFFF" android:textSize="16sp" android:textStyle="bold" />
        <Button android:id="@+id/btnTestVoice" android:layout_width="match_parent" android:layout_height="46dp"
            android:layout_marginTop="10dp" android:backgroundTint="#1E293B" android:text="Test Hindi/Tamil Voice Check" android:textAllCaps="false" android:textColor="#38BDF8" android:textSize="14sp" />
    </LinearLayout>
</ScrollView>
EOF

cat << 'EOF' > app/src/main/res/layout/overlay_bar.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:background="@drawable/pill_bg" android:orientation="vertical" android:paddingHorizontal="14dp" android:paddingVertical="10dp" android:layout_margin="8dp">
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:gravity="center_vertical" android:orientation="horizontal">
        <TextView android:id="@+id/tvStatus" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="Live • Listening" android:textColor="#38BDF8" android:textSize="12sp" android:textStyle="bold" />
        <Button android:id="@+id/btnLangToggle" android:layout_width="58dp" android:layout_height="32dp"
            android:backgroundTint="#1E293B" android:padding="0dp" android:text="HI/TA" android:textColor="#FFFFFF" android:textSize="11sp" />
        <Button android:id="@+id/btnPauseResume" android:layout_width="64dp" android:layout_height="32dp"
            android:layout_marginStart="6dp" android:backgroundTint="#0284C7" android:padding="0dp" android:text="Pause" android:textColor="#FFFFFF" android:textSize="11sp" />
        <Button android:id="@+id/btnClose" android:layout_width="34dp" android:layout_height="32dp"
            android:layout_marginStart="6dp" android:backgroundTint="#DC2626" android:padding="0dp" android:text="X" android:textColor="#FFFFFF" android:textSize="11sp" />
    </LinearLayout>
    <TextView android:id="@+id/tvLiveText" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_marginTop="4dp" android:maxLines="2" android:text="Course play karein, live voice translation shuru..." android:textColor="#F8FAFC" android:textSize="13sp" />
</LinearLayout>
EOF

