// Windows Media Foundation MP4 sink. Input is a fixed-size offline render,
// interleaved with the game's audio parameters, on the inherited stdin pipe.
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Collections.Generic;

internal static class ReplayEncoder
{
    const int Width = 1280, Height = 720, Fps = 30, Hz = 44100;
    const int FrameBytes = Width * Height * 4, Samples = Hz / Fps;
    const long Second = 10000000;
    const string Base = "-0000-0010-8000-00aa00389b71";

    [DllImport("mfplat.dll")] static extern int MFStartup(int version, int flags);
    [DllImport("mfplat.dll")] static extern int MFShutdown();
    [DllImport("mfplat.dll")] static extern int MFCreateMediaType(out Attributes type);
    [DllImport("mfplat.dll")] static extern int MFCreateSample(out Sample sample);
    [DllImport("mfplat.dll")] static extern int MFCreateMemoryBuffer(int length, out Buffer buffer);
    [DllImport("mfreadwrite.dll", CharSet=CharSet.Unicode, ExactSpelling=true)]
    static extern int MFCreateSinkWriterFromURL(string url, IntPtr stream, IntPtr attributes, out Writer sink);

    // COM slots follow mfobjects.h and mfreadwrite.h. Unused slots are reserved.
    [ComImport, Guid("2cd2d921-c447-44a7-a13c-4adabfc247e3"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface Attributes {
        void GetItem(); void GetItemType(); void CompareItem(); void Compare();
        void GetUINT32(); void GetUINT64(); void GetDouble(); void GetGUID();
        void GetStringLength(); void GetString(); void GetAllocatedString();
        void GetBlobSize(); void GetBlob(); void GetAllocatedBlob(); void GetUnknown();
        void SetItem(); void DeleteItem(); void DeleteAllItems();
        void SetUINT32(ref Guid key, int value);
        void SetUINT64(ref Guid key, long value);
        void SetDouble();
        void SetGUID(ref Guid key, ref Guid value);
    }
    [ComImport, Guid("c40a00f2-b93a-4d80-ae8c-5a1c634f58e4"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface Sample {
        // IMFAttributes
        void Slot1(); void Slot2(); void Slot3(); void Slot4(); void Slot5();
        void Slot6(); void Slot7(); void Slot8(); void Slot9(); void Slot10();
        void Slot11(); void Slot12(); void Slot13(); void Slot14(); void Slot15();
        void Slot16(); void Slot17(); void Slot18(); void Slot19(); void Slot20();
        void Slot21(); void Slot22(); void Slot23(); void Slot24(); void Slot25();
        void Slot26(); void Slot27(); void Slot28(); void Slot29(); void Slot30();
        void GetSampleFlags(); void SetSampleFlags(); void GetSampleTime();
        void SetSampleTime(long time);
        void GetSampleDuration();
        void SetSampleDuration(long time);
        void GetBufferCount(); void GetBufferByIndex(); void ConvertToContiguousBuffer();
        void AddBuffer(Buffer buffer);
    }
    [ComImport, Guid("045fa593-8799-42b8-bc8d-8968c6453507"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface Buffer {
        void Lock(out IntPtr ptr, IntPtr capacity, IntPtr used);
        void Unlock();
        void GetCurrentLength();
        void SetCurrentLength(int size);
    }
    [ComImport, Guid("3137f1cd-fe5e-4805-a5d8-fb477448cb3d"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface Writer {
        void AddStream(Attributes mediaType, out int index);
        void SetInputMediaType(int index, Attributes mediaType, IntPtr options);
        void BeginWriting();
        void WriteSample(int index, Sample sample);
        void SendStreamTick(); void PlaceMarker(); void NotifyEndOfSegment(); void Flush();
        void Finish();
    }
    static void Check(int hr) { Marshal.ThrowExceptionForHR(hr); }
    static void Set(Attributes t, string key, int value) {
        Guid k = new Guid(key); t.SetUINT32(ref k, value);
    }
    static void Pair(Attributes t, string key, int a, int b) {
        Guid k = new Guid(key); t.SetUINT64(ref k, ((long)a << 32) | (uint)b);
    }
    static Attributes Media(bool video, string subtype) {
        Attributes t; Check(MFCreateMediaType(out t));
        Guid major = new Guid("48eba18e-f8c9-4687-bf11-0a74c9f96a8f");
        Guid sub = new Guid("f7e34c9a-42e8-4714-b74b-cb29d72c35e5");
        Guid kind = new Guid((video ? "73646976" : "73647561") + Base);
        Guid format = new Guid(subtype + Base);
        t.SetGUID(ref major, ref kind);
        t.SetGUID(ref sub, ref format);
        if (video) {
            Pair(t,"1652c33d-d6b2-4012-b834-72030849a37d",Width,Height);
            Pair(t,"c459a2e8-3d2c-4e44-b132-fee5156c7bb0",Fps,1);
            Pair(t,"c6376a1e-8d0a-4027-be45-6d9a0ad39bb6",1,1);
            Set(t,"e2724bb8-e676-4806-b4b2-a8d6efb44ccd",2); // progressive
        } else {
            Set(t,"37e48bf5-645e-4c5b-89de-ada9e29b696a",2);
            Set(t,"5faeeae7-0290-4c31-9e8a-c534f68d9dba",Hz);
            Set(t,"f2deb57f-40fa-4764-aa33-ed4f2d1ff669",16);
        }
        return t;
    }
    static int Configure(Writer sink, bool video) {
        Attributes output = Media(video,video ? "34363248" : "00001610"); // H.264 / AAC
        Attributes input = Media(video,video ? "00000016" : "00000001"); // RGB32 / PCM
        if (video) {
            Set(output,"20332624-fb0d-4d9e-bd0d-cbf6786c102e",6500000);
            Set(input,"644b4e48-1e02-4516-b0eb-c01ca9d49ac6",Width*4);
        } else {
            Set(output,"1aab75c8-cfef-451c-ab95-ac034b8e1731",16000);
            Set(input,"1aab75c8-cfef-451c-ab95-ac034b8e1731",Hz*4);
            Set(input,"322de230-9eeb-43bd-ab7a-ff412251541d",4);
        }
        int index;
        sink.AddStream(output,out index);
        sink.SetInputMediaType(index,input,IntPtr.Zero);
        Marshal.ReleaseComObject(input);
        Marshal.ReleaseComObject(output);
        return index;
    }
    static void Write(Writer sink,int index,byte[] bytes,int frame) {
        Sample sample; Buffer buffer;
        Check(MFCreateSample(out sample));
        Check(MFCreateMemoryBuffer(bytes.Length,out buffer));
        try {
            IntPtr ptr; buffer.Lock(out ptr,IntPtr.Zero,IntPtr.Zero);
            try { Marshal.Copy(bytes,0,ptr,bytes.Length); } finally { buffer.Unlock(); }
            buffer.SetCurrentLength(bytes.Length);
            sample.AddBuffer(buffer);
            long time = frame * Second / Fps;
            sample.SetSampleTime(time);
            sample.SetSampleDuration((frame+1) * Second / Fps - time);
            sink.WriteSample(index,sample);
        } finally {
            Marshal.ReleaseComObject(buffer);
            Marshal.ReleaseComObject(sample);
        }
    }

    static byte[] ReadExact(BinaryReader input,int length) {
        byte[] data=input.ReadBytes(length);
        if(data.Length!=length) throw new EndOfStreamException();
        return data;
    }

    // One block per frame, independent of GPU speed and the user's audio device.
    sealed class Mixer {
        readonly short[][] waves = new short[5][];
        readonly List<Effect> active = new List<Effect>();
        readonly byte[] pcm = new byte[Samples*4];
        readonly int scoreMode;
        double engine, wheels;
        sealed class Effect { public int Id; public double Offset; }
        public Mixer(BinaryReader input,int music) {
            scoreMode=music;
            for(int i=0;i<waves.Length;i++) {
                int n=input.ReadInt32();
                if(n<2 || n>8000000 || n%2!=0) throw new InvalidDataException();
                waves[i]=new short[n/2];
                System.Buffer.BlockCopy(ReadExact(input,n),0,waves[i],0,n);
            }
        }
        void Put(int offset,double value) {
            short v=(short)Math.Max(-32767,Math.Min(32767,value));
            pcm[offset]=(byte)v;
            pcm[offset+1]=(byte)(v>>8);
        }
        public byte[] Mix(BinaryReader input,int frame,int count) {
            double pitch=input.ReadSingle()*.5, gain=Math.Pow(10,input.ReadSingle()/20.0);
            double roll=input.ReadSingle()*.5, rumble=Math.Pow(10,input.ReadSingle()/20.0);
            int flags=input.ReadInt32();
            for(int i=1;i<=3;i++) if((flags&(1<<i))!=0) active.Add(new Effect {Id=i});
            for(int i=0;i<Samples;i++) {
                double mono=waves[0][(int)engine]*gain+waves[0][(int)wheels]*rumble;
                engine=(engine+pitch)%waves[0].Length;
                wheels=(wheels+roll)%waves[0].Length;
                for(int j=active.Count-1;j>=0;j--) {
                    Effect effect=active[j];
                    short[] wave=waves[effect.Id];
                    mono+=wave[(int)effect.Offset]*(effect.Id==3 ? .63 : 1.0);
                    effect.Offset+=effect.Id==3 ? 32000.0/Hz : .5;
                    if(effect.Offset>=wave.Length) active.RemoveAt(j);
                }
                int pos=frame*Samples+i;
                int music=(pos/2)*2;
                double fade=Math.Min(1.0,Math.Min(pos/440.0,((long)count*Samples-pos)/4400.0));
                // Mode 2 carries the campaign's looping mono score.
                if(scoreMode==2) mono+=waves[4][(pos/2)%waves[4].Length]*.36;
                bool score=scoreMode==1 && music+1<waves[4].Length;
                Put(i*4,fade*(mono+(score ? waves[4][music]*.70 : 0.0)));
                Put(i*4+2,fade*(mono+(score ? waves[4][music+1]*.70 : 0.0)));
            }
            return pcm;
        }
    }
    static void Encode(string path,BinaryReader input) {
        int count=input.ReadInt32();
        if(count<=0) throw new InvalidDataException();
        var mixer=new Mixer(input,input.ReadInt32());
        Writer sink;
        Check(MFCreateSinkWriterFromURL(path,IntPtr.Zero,IntPtr.Zero,out sink));
        try {
            int video=Configure(sink,true), audio=Configure(sink,false);
            sink.BeginWriting();
            byte[] frame=new byte[FrameBytes];
            for(int i=0;i<count;i++) {
                byte[] sound=mixer.Mix(input,i,count);
                int n=0;
                while(n<FrameBytes) {
                    int read=input.Read(frame,n,FrameBytes-n);
                    if(read<=0) throw new EndOfStreamException();
                    n+=read;
                }
                for(int p=0;p<FrameBytes;p+=4) {
                    byte red=frame[p]; frame[p]=frame[p+2]; frame[p+2]=red;
                }
                Write(sink,video,frame,i);
                Write(sink,audio,sound,i);
            }
            sink.Finish();
        } finally { Marshal.ReleaseComObject(sink); }
    }

    [MTAThread]
    static int Main(string[] args) {
        if(args.Length!=1 || !args[0].EndsWith(".mp4",StringComparison.OrdinalIgnoreCase)) return 1;
        string path=args[0], temp=path+".partial.mp4";
        if(File.Exists(path)||File.Exists(temp)) return 2;
        try {
            Check(MFStartup(0x20070,0));
            try {
                using(var input=new BinaryReader(Console.OpenStandardInput(65536))) Encode(temp,input);
            } finally { MFShutdown(); }
            File.Move(temp,path);
            return 0;
        } catch(Exception e) {
            Console.Error.WriteLine(e.ToString());
            try { File.Delete(temp); } catch(IOException) {}
            return 3;
        }
    }
}
