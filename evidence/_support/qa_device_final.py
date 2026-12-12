import pathlib,runpy,sys
sys.argv.extend(['--commit','ba2c4b64cbb272f30ff76642f231fad7ac7834d4'])
runpy.run_path(str(pathlib.Path(__file__).with_name('qa_device.py')),run_name='__main__')
