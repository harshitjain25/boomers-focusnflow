import pathlib,runpy,sys
sys.argv.extend(['--environment','Local Firebase emulator','--mode','debug'])
runpy.run_path(str(pathlib.Path(__file__).with_name('qa_device.py')),run_name='__main__')
