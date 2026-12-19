# Dino Hunt — Unreal Engine 5.6 C++ forest prototype 0.8

এটি কম্পিউটার ও Android পরীক্ষার সোর্স প্রজেক্ট। Unreal Editor দিয়ে কম্পাইল বা প্লে টেস্ট করা হয়নি।

## কম্পিউটারে চালানোর ধাপ

1. Unreal Engine 5.6 এবং তার উপযোগী C++ টুলচেইনসহ কম্পিউটারে ZIP এক্সট্র্যাক্ট করুন। Windows-এ DinoHunt.uproject থেকে Generate Visual Studio project files চালান। Development Editor ও Win64 দিয়ে DinoHuntEditor বিল্ড করুন।
2. DinoHunt.uproject খুলুন। Python Editor Script Plugin চালু রাখুন। Output Log-এর Python মোডে নিচের লাইনটি একবার চালান। এটি Import ফোল্ডারের টেক্সচার ও WAV থেকে Generated ফোল্ডারে গেমের উপকরণ বানাবে।

```python
import unreal, runpy, os; runpy.run_path(os.path.join(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir()), 'Import', 'setup.py'))
```

3. Save All করে Play চাপুন। Entry ম্যাপে C++ দিয়ে পরীক্ষার মাঠ আর মডেল তৈরি হয়। ম্যাপটি খালি দেখালে Play চালু আছে কিনা দেখুন। মডেল ধূসর বা শব্দ না থাকলে Generated ও Output Log দেখুন।
4. WASD দিয়ে হাঁটুন, মাউস দিয়ে ঘুরুন। Z দিয়ে ১–৮ গুণ জুম, R দিয়ে রিসেট, E দিয়ে টার্গেটের দিক ও দূরত্ব, Space ধরে কামড়। ৪.১ মিটারের মধ্যে টার্গেট সামনে রাখুন। শেষে Enter দিয়ে আবার খেলুন। টাচে বাঁদিকে মুভ, মাঝে সোয়াইপ ও ডানদিকে ZOOM, SCENT, BITE।
5. Android প্যাকেজ করতে Unreal-এর উপযোগী Android SDK ও NDK সেটআপ আলাদাভাবে প্রয়োজন। আগে Editor-এ মডেল, সাউন্ড, কন্ট্রোল ও আলো পরীক্ষা করুন।

## সীমা ও পরীক্ষা

এখানে একটি চলন্ত টার্গেট, গাছ ও ফার্নের আড়াল, কুয়াশা, খেলোয়াড়ের পায়ের নড়াচড়া, কামড়ের অ্যানিমেশন আর দশ মিনিটের একটি রাউন্ড আছে। গাছের সঙ্গে সংঘর্ষ নেই। ZIP-এ Import ফোল্ডারে গাছের দুটি PNG আছে। GitHub থেকে চালালে একই ফাইল godot/art থেকে নেওয়া হয়। সম্পূর্ণ জঙ্গল, হাঁটার রিগ, প্রতিদ্বন্দ্বী বট ও অনলাইন সার্ভার এই সংস্করণে নেই। Content/Field/rex.bin ফাইলে নিজস্ব মেশ ডেটা রয়েছে। সেটি সরাবেন না।

Standalone logic tests cover jaw timing, gait, bite delay, range, cooldown, facing, zoom, scent, win and timeout. Run from the project root with a C++17 compiler.

```sh
g++ -std=c++17 Tests/rules.cpp -o rules && ./rules
```

## Honor X7b-তে পরীক্ষার জন্য Linux বিল্ড

Android-এর সব ডিভাইসের জন্য আপাতত ARM64, OpenGL ES, ASTC (স্ক্রিপ্টে), ৩০ FPS সীমা এবং কাছের ছায়ার জন্য একটি ক্যাসকেড রাখা হয়েছে। ডানদিকে প্রতি আধা সেকেন্ডে গড় FPS দেখা যাবে। ডিভাইসে ফলাফল যাচাই করা বাকি।

Android সমর্থনসহ UE 5.6, Linux C++ টুলচেইন, JDK 21, SDK 35, Build Tools 35.0.1 এবং NDK r27c প্রয়োজন। Epic-এর Turnkey দিয়ে Android সেটআপ যাচাই করুন। UE_ROOT, JAVA_HOME ও ANDROID_HOME সেট করে এই ফোল্ডারে `./build-android.sh` চালান। সম্পূর্ণ চেকআউট অথবা Import-এ flora2.png ও flora3.png লাগবে। আমদানির সময় একই নামের টেক্সচার ও অডিও আবার লেখা হবে। স্ক্রিপ্টটি এখনও UE-তে পরীক্ষা করা হয়নি।

Development বিল্ডে স্থানীয় ডিবাগ কী ব্যবহারের কথা। স্ক্রিপ্ট শেষে apksigner দিয়ে স্বাক্ষর যাচাই করে Saved-এর মধ্যে APK-র পথ দেখায়। ব্যক্তিগত কী কখনো কমিট করবেন না। USB ডিবাগিং চালু করে সংযুক্ত ফোনে `adb install -r "APK_PATH"` দিয়ে ইনস্টল করুন। একই দৃশ্য ও একই সময় ধরে Godot ও Unreal-এ হাঁটা, জুম ও কামড়ের সময় FPS তুলনা করুন। Unreal-এর ৩০ FPS সীমা তুলনার সময় বিবেচনায় রাখুন।
