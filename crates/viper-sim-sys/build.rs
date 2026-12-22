
type Error = Box<dyn core::error::Error>;
type Result<T, E = Error> = core::result::Result<T, E>;

fn main() -> Result<()> {
    Ok(())
}
